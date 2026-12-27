"""Aba Revisao do mapa: acha objeto fora do lugar na medicao do jogo e propoe a correcao.

Tudo sai de .local/map-export.json; nada aqui tem coordenada escrita a mao.
O que ja foi corrigido some da medicao, entao fica guardado em tools/mapa_corrigidos.json,
com o texto e a caixa de antes, para a pagina mostrar antes e depois.
Uso: python tools/mapa_revisao.py [medicao.json]   (autoteste e lista no terminal)
     python tools/mapa_revisao.py --guardar antes.json   (medicao de antes; so guarda o que tem texto em FEITO)

O que nao vira achado, para a lista ficar curta:
- encosto de ate 12 cm em parede ou teto, e folga de ate 4 cm no apoio (nao se ve no jogo);
- planta, arbusto, rua, corrimao, cano e acabamento encostando em outra coisa;
- suporte de camera embutido na parede;
- porta de transicao (atras dela a parede e inteira) e cenas a parte, que so existem no roteiro.
"""
import base64
import collections
import contextlib
import copy
import io
import json
import math
import pathlib
import re
import sys
import unicodedata

import numpy as np

import mapa_objetos
import mapa_sketch as sketch

KINDS = {"altura": "Altura e apoio", "janela": "Janelas", "porta": "Portas", "cruza": "Um atravessando o outro", "passagem": "Passagem apertada", "placa": "Placas que não dá para ler"}
TOUCH, REST = 0.12, 0.04  # encosto e folga no apoio
BODY, TIGHT, WIDE = 0.3, 0.35, 0.375  # raio do jogador (player.gd), folga minima e folga boa
EXTINGUISHER_TOP = 1.6
# Nunca flutuam nem afundam por engano: ou sao da construcao ou sao folhagem.
FIXED = {"Rua e calçada", "Corrimão e escada", "Fio e cano", "Peça solta", "Acabamento de parede", "Fachada", "Árvore", "Arbusto",
         "Moldura de janela", "Porta", "Persiana", "Carro", "Poste"}
LEAFY = {"Árvore", "Arbusto", "Vaso de planta"}
# Objetos do roteiro que podem mudar: conferido no codigo e nos testes dos capitulos.
SAFE = {
    "meeting_terminal": "A história só usa o clique nele; nenhum capítulo nem teste depende da posição.",
    "diagram": "A história só usa o clique nele; nenhum capítulo nem teste depende da posição.",
    "research_breakers": "A área de clique já está no lado certo; só o desenho da caixa está virado. Nenhum capítulo nem teste muda.",
}
DOOR_WHY = "A tranca e a ordem da história continuam iguais, e a porta aberta não barra o jogador."
CLOSED_DOORS = {"core"}  # a porta que se recusa a abrir no final: o sentido dela nao importa
STORY = "A história usa: só mexo se você quiser."
# Achado que espera a pessoa: o motivo e, se a proposta automatica nao servir, outra com o deslocamento.
# O resto e erro claro e vai para FEITO depois de corrigido.
WAITING = {
    "altura-extintor": ("Você pediu para eu não mexer nos extintores agora.",),
    "altura-usar-terminal": (STORY,),
    "altura-examinar-interruptor": (STORY, "Encostar na lateral da mesa, atrás do terminal, na mesma altura.", [-0.32, 0, 0, 0, 1]),
    "placa-cam-04": ("É pista da história: diz a porta certa do rack. Hoje ela só aparece quando o jogador clica na câmera; na parede, entrega a resposta mais cedo.",
                     "Passar a etiqueta para o lado da planta de emergência.", [0, 0, 0.7, 0, 1]),
}
CHOSEN = pathlib.Path(__file__).with_name("mapa_aplicadas.json")  # altura que a pessoa escolheu no mapa: nao reclamar dela
DONE = pathlib.Path(__file__).with_name("mapa_corrigidos.json")
# Comeco do codigo do achado: (o que eu fiz, como esta agora, tipo do objeto que andou se nao for o do achado).
FEITO = {
    "altura-lampada-fluorescente-escada-principal-0": ("Prendi a luminária deitada na parede do patamar. A luz continua no mesmo ponto.", "Encostada na parede do fundo."),
    "altura-lampada": ("Subi a luminária.", "Encostada no teto."),
    "altura-luz-de-emergencia": ("Subi a lâmpada, e também as três do corredor de pesquisa.", "Encostada no teto."),
    "altura-ler-aviso": ("Encostei o aviso na parede, na mesma altura.", "Colado na parede. O clique continua igual."),
    "altura-pavimento": ("Dei uma chapa e duas hastes até o teto, e cheguei a placa 30 cm para o lado, longe da câmera.", "Pendurada no teto, com o texto inteiro à vista."),
    "altura-usar-projetor": ("Pus o projetor em cima da mesa de reunião.", "Apoiado no tampo. O clique continua igual."),
    "altura-rack-2b": ("Encostei a placa na parede, logo acima do rack.", "Colada na parede, em cima do rack."),
    "altura-fileira": ("Pus cada fileira de pé na sua tábua e diminuí as duas de baixo, que têm menos vão.", "Nenhum livro atravessa a madeira."),
    "janela-peca-da-escada-escada-principal--": ("Passei a placa para o trecho de parede entre as duas janelas.", "Janela livre, placa na parede."),
    "janela-peca-da-escada": ("Andei com a placa 65 cm, para fora da janela.", "Janela livre, placa ao lado da porta."),
    "janela-detalhe-da-fachada-fora-81x28": ("Desci a grade de ventilação para baixo da janela.", "Janela da sala de reuniões livre."),
    "janela-": ("Andei com a janela da sala de reuniões 30 cm; o pilar ficou onde estava.", "O pilar não tampa mais o vidro."),
    "porta-": ("Virei a folha para dentro da sala. Tranca e ordem da história iguais.", "Aberta, a porta não ocupa o corredor."),
    "cruza-estante": ("Afastei uma estante da outra, com os livros junto.", "Lado a lado, sem se atravessar."),
    "cruza-abrir-quadro": ("Girei a caixa de força, que estava de lado.", "Chapada na parede, de frente para o corredor. O clique continua igual."),
    "passagem-": ("Cheguei o arquivo de aço 20 cm para o lado.", "Passagem com 84 cm.", "Arquivo de aço"),
    "placa-edificio": ("Trouxe a placa da portaria para a frente da viga.", "Texto inteiro à vista, sobre a porta."),
    "placa-": ("Trouxe o texto 1 cm para a frente da chapa escura que o cobria.", "Texto claro sobre a chapa."),
}
CORRIDORS = {"Corredor", "Corredor 2º", "Corredor de pesquisa", "Contenção"}
CORNERS = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])
CUBE = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])


def cm(v):
    return f"{v * 100:.0f} cm" if v < 0.995 else f"{v:.2f} m".replace(".", ",")


def of(name):
    """da mesa, do arquivo de aço."""
    return ("do " if name.lower().startswith("a") else "da ") + name.lower()


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", unicodedata.normalize("NFD", text.lower()).encode("ascii", "ignore").decode()).strip("-")[:28]


def turn_of(at):
    return mapa_objetos.zone(at[0], at[2])[1]


class Scene:
    """Todas as pecas medidas, com triangulos reais e a caixa de cada objeto da aba Objetos."""

    def __init__(self, data, objects):
        self.data, self.objects = data, objects
        self.shapes = {k: (np.frombuffer(base64.b64decode(r["p"]), "<f4").reshape(-1, 3).astype(float),
                           np.frombuffer(base64.b64decode(r["f"]), "<i4").reshape(-1, 3)) for k, r in data["shapes"].items()}
        self.raw = data["models"] + data["meshes"]
        self.models = len(data["models"])
        self.b = np.array([[*r["min"], *np.add(r["min"], r["size"])] if i < self.models else sketch.bounds(r) for i, r in enumerate(self.raw)], float)
        self.cache = {}
        at = {id(r): i for i, r in enumerate(self.raw)}
        self.parts = [[at[id(r)] for r in o["raw"]] for o in objects]
        self.owner = {i: n for n, parts in enumerate(self.parts) for i in parts}
        self.kind = [mapa_objetos.ORDER[o["t"]] for o in objects]
        self.box = [np.concatenate([self.b[p][:, :3].min(0), self.b[p][:, 3:].max(0)]) if p else None for p in self.parts]
        # Parede, piso e teto: o que a aba Objetos nao lista como objeto.
        self.form = [None if i < self.models or i in self.owner else sketch.classify(b) for i, b in enumerate(self.b)]
        self.big = np.max(self.b[:, 3:] - self.b[:, :3], 1) > 0.25

    def mesh(self, i):
        if i not in self.cache:
            r = self.raw[i]
            if i < self.models:
                points, faces = self.shapes[r["shape"]]
                self.cache[i] = points @ np.array(r["basis"]) + r["origin"], faces
            else:
                self.cache[i] = CORNERS * r["size"] @ np.array(r["basis"]) + r["center"], CUBE
        return self.cache[i]

    def solid(self, i):
        """Caixa girada: centro, eixos, meias medidas."""
        r, basis = self.raw[i], np.array(self.raw[i]["basis"], float)
        scale = np.linalg.norm(basis, axis=1)
        if i < self.models:
            points = self.shapes[r["shape"]][0]
            low, high = points.min(0), points.max(0)
            return (low + high) / 2 @ basis + r["origin"], basis / scale[:, None], (high - low) / 2 * scale
        return np.array(r["center"], float), basis / scale[:, None], np.array(r["size"]) / 2 * scale

    def enters(self, i, j):
        """A superficie de verdade de `i` passa por dentro da caixa de `j`? (banco em L tem caixa quase toda vazia)"""
        center, axes, half = self.solid(j)
        vertices, faces = self.mesh(i)
        inner = np.maximum(half - 0.03, half * 0.5)
        for a, b, c in vertices[faces]:
            k = int(np.ceil(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / 0.04)) + 1
            u, w = np.array([(p, q) for p in range(k + 1) for q in range(k + 1 - p)]).T / k
            if np.any(np.all(abs((a + np.outer(u, b - a) + np.outer(w, c - a) - center) @ axes.T) < inner, 1)):
                return True
        return False

    def near(self, b, gap=0.0):
        return np.flatnonzero(np.all((self.b[:, :3] <= b[3:] + gap) & (self.b[:, 3:] >= b[:3] - gap), 1))

    def heights(self, points, top, skip=(), only=None):
        """Superficie mais alta abaixo de `top` em cada ponto (x, z), e de quem ela e."""
        out, who = np.full(len(points), -99.0), np.full(len(points), -1)
        low, high = points.min(0), points.max(0)
        for i in self.near(np.array([low[0], -99, low[1], high[0], top, high[1]])) if only is None else only:
            if i in skip or i in self.owner and self.kind[self.owner[i]] in LEAFY:
                continue
            vertices, faces = self.mesh(i)
            a, b, c = vertices[faces].transpose(1, 0, 2)
            den = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2])
            good = abs(den) > 1e-9
            a, b, c, den = a[good], b[good], c[good], den[good]
            for k, (x, z) in enumerate(points):
                u = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / den
                v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / den
                y = (u * a[:, 1] + v * b[:, 1] + (1 - u - v) * c[:, 1])[(u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)]
                y = y[y <= top]
                if len(y) and y.max() > out[k]:
                    out[k], who[k] = y.max(), i
        return out, who

    def feet(self, parts, count=12):
        """Pontos mais baixos do objeto, espalhados."""
        points = np.concatenate([self.mesh(i)[0] for i in parts])
        base = points[:, 1].min()
        low = points[points[:, 1] < base + 0.015][:, [0, 2]]
        low = low[np.unique(np.round(low / 0.05).astype(int), axis=0, return_index=True)[1]]
        if len(low) > count:
            low = low[np.linspace(0, len(low) - 1, count).astype(int)]
        return base, low.mean(0) + (low - low.mean(0)) * 0.97

    def gaps(self, n):
        """Distancia ate a parede de cada lado, ate o teto, e se encosta em algum movel."""
        b, own = self.box[n], set(self.parts[n])
        out, held = {}, False
        for i in self.near(b, 3.0):
            o = self.b[i]
            if i in own or not self.big[i]:
                continue
            apart = np.maximum(self.b[i][:3] - b[3:], b[:3] - o[3:])
            if i < self.models:
                held |= bool(np.all(apart <= 0.02) and o[4] > b[1] + 0.03)
                continue
            for axis in range(3):
                others = [k for k in range(3) if k != axis]
                if not all(apart[k] < -0.005 for k in others) or axis == 1 and o[1] < b[1]:
                    continue
                side = 1 if o[axis] + o[axis + 3] > b[axis] + b[axis + 3] else -1
                out[axis, side] = min(out.get((axis, side), 9), max(float(apart[axis]), 0))
        return out, held

    def inside(self, n, margin=0.1):
        """O proprio objeto e tudo o que esta dentro da caixa dele (livros da estante, frisos do pilar)."""
        b = self.box[n]
        size = np.prod(b[3:] - b[:3])
        return [n] + [k for k, o in enumerate(self.box) if o is not None and k != n and np.prod(o[3:] - o[:3]) < size
                      and np.all((o[:3] + o[3:]) / 2 > b[:3] - margin) and np.all((o[:3] + o[3:]) / 2 < b[3:] + margin)]

    def free(self, b, skip):
        """Nada de outro objeto nem parede dentro da caixa `b`."""
        return not any(i not in skip and np.all(np.minimum(self.b[i][3:], b[3:]) - np.maximum(self.b[i][:3], b[:3]) > 0.02) for i in self.near(b))


def depth(a, b):
    """Quanto duas caixas giradas se atravessam (eixo separador). Devolve medida e eixo."""
    (ca, axes_a, half_a), (cb, axes_b, half_b) = a, b
    best = 9.0, None
    for axis in (*axes_a, *axes_b, *(np.cross(u, v) for u in axes_a for v in axes_b)):
        size = np.linalg.norm(axis)
        if size < 1e-6:
            continue
        axis = axis / size
        over = (half_a * abs(axes_a @ axis)).sum() + (half_b * abs(axes_b @ axis)).sum() - abs((cb - ca) @ axis)
        if over <= 0:
            return 0.0, None
        if over < best[0]:
            best = over, axis if (ca - cb) @ axis >= 0 else -axis
    return best


class Review:
    def __init__(self, data, collected):
        self.s, self.rooms, self.out = Scene(data, collected["objects"]), collected["rooms"], {}
        self.items = {i["id"] for i in data["items"]}
        for step in (self.height, self.shelves, self.windows, self.doors, self.crossing, self.twins, self.signs, self.passages):
            step()
        # Mesmo defeito, no mesmo objeto e na mesma sala, vira um achado so (as fileiras de livros).
        order = list(KINDS)
        self.found = sorted(self.out.values(), key=lambda f: (f["st"] != "", order.index(f["k"]), f["l"], f["r"], f["id"]))

    def add(self, kind, n, what, fix="", moves=None, group="", story=None, status="", why="", face=None, name="", pieces=(), shift=None):
        """moves: {objeto: [dx, dy, dz, giro, escala da altura]} em coordenadas do jogo. pieces e shift: so estas pecas de `n` andam."""
        o, b = self.s.objects[n], self.s.box[n] if self.s.box[n] is not None else None
        if o["l"] == mapa_objetos.APART or o["w"]:
            return
        x, z = face[:2] if face else ((b[0] + b[3]) / 2, (b[2] + b[5]) / 2)
        if o["s"] if story is None else story:
            path = self.s.raw[self.s.parts[n][0]]["path"].split("/") if self.s.parts[n] else []
            item = next((p for p in path if p in self.items), "")
            status, why = ("", SAFE[item]) if item in SAFE else ("story", STORY)
        key = f"{kind}-{slug(o['n'])}-{slug(o['r'])}-{group or f'{x * 10:.0f}x{z * 10:.0f}'}"
        name = name or (f"Placa “{o['n'][:30].strip()}{'…' if len(o['n']) > 30 else ''}”" if self.s.kind[n] == "Placa e letreiro" else o["n"])
        _, turn, place = mapa_objetos.zone(x, z)
        mid = np.mean([self.s.b[i] for i in pieces], 0) if pieces else b
        at = turn @ [x, (mid[1] + mid[4]) / 2 if mid is not None else 1.2, z] + place
        f = self.out.setdefault(key, dict(id=key, k=kind, l=o["l"], r=o["r"], n=name, what=what, fix=fix, st=status, why=why,
                                          at=[round(float(v), 2) for v in at], o=[], to=[], v=self.facing(n, turn) if not face else [round(float(v), 2) for v in (turn @ [face[2], 0, face[3]])[[0, 2]]]))
        for k, (dx, dy, dz, yaw, tall) in (moves or ({} if pieces else {n: [0, 0, 0, 0, 1]})).items():
            f["o"].append(k)
            f["to"].append([round(float(v), 3) for v in (*(turn @ [dx, dy, dz]), yaw, tall)])
        if not moves:
            f["to"] = []
        if pieces:
            assert len(o["g"]) == len(self.s.parts[n]), "a pagina acha a peca pela ordem"
            f["x"], f["xt"] = [[n, self.s.parts[n].index(i)] for i in pieces], [*(round(float(v), 3) for v in turn @ shift), 0, 1]

    def facing(self, n, turn):
        """Para onde o objeto olha: o contrario da parede mais perto."""
        if self.s.box[n] is None:
            return [0, 1]
        walls = [(d, axis, side) for (axis, side), d in self.s.gaps(n)[0].items() if axis != 1 and d < 0.6]
        away = np.zeros(3)
        if walls:
            _, axis, side = min(walls)
            away[axis] = -side
        away = turn @ away
        return [round(float(away[0]), 2), round(float(away[2]), 2)]

    # ------------------------------------------------------------------ altura
    def height(self):
        s = self.s
        for n, o in enumerate(s.objects):
            b, kind = s.box[n], s.kind[n]
            if b is None or kind in FIXED or kind == "Livros":
                continue
            floor = o["y"]  # altura da base sobre o piso do andar
            top = floor + b[4] - b[1]
            if kind == "Extintor" and top > EXTINGUISHER_TOP + 0.02:
                drop = top - EXTINGUISHER_TOP
                self.add("altura", n, f"Pendurado alto demais: a ponta de cima fica a {cm(top)} do piso, quando o normal é até {cm(EXTINGUISHER_TOP)}.",
                         f"Descer {cm(drop)}, no mesmo lugar da parede.", {n: [0, -drop, 0, 0, 1]})
                continue
            base, points = s.feet(s.parts[n])
            under, who = s.heights(points, base + 0.12, set(s.parts[n]))
            air = base - under
            sides, held = s.gaps(n)
            nearest = min(sides.items(), key=lambda q: q[1], default=((1, 1), 9))
            if air.min() > (0.1 if kind == "Placa e letreiro" else REST) and nearest[1] > TOUCH and not held:
                if kind == "Placa e letreiro" and any(np.hypot(d["at"][0] - (b[0] + b[3]) / 2, d["at"][2] - (b[2] + b[5]) / 2) < 0.6 for d in s.data["doors"]):
                    continue  # em cima de uma porta: o batente nao entra na medicao
                self.floating(n, float(air.min()), sides, s.form[who[air.argmin()]] != "floor")
            elif np.median(air) < -REST and nearest[1] > TOUCH and s.form[who[np.argsort(air)[len(air) // 2]]] == "floor":
                self.add("altura", n, f"Está {cm(-np.median(air))} enterrado no piso.", f"Subir {cm(-np.median(air))}, até apoiar no piso.",
                         {n: [0, -float(np.median(air)), 0, 0, 1]})

    def floating(self, n, air, sides, over):
        s, b = self.s, self.s.box[n]
        ceiling = sides.get((1, 1), 9)
        walls = sorted((d, axis, side) for (axis, side), d in sides.items() if axis != 1)
        lamp = s.kind[n].startswith("Luz")
        where = f"{cm(ceiling)} abaixo do teto" if ceiling < 3 else ""
        if walls and walls[0][0] < 1:
            where += (" e " if where else "") + f"a {cm(walls[0][0])} da parede"
        if (lamp or "Placa" in s.kind[n]) and ceiling < 0.6 and not (walls and walls[0][0] < ceiling):
            self.add("altura", n, f"Está no ar, sem nada segurando: {where}.", f"Subir {cm(ceiling)}, até encostar no teto.", {n: [0, ceiling, 0, 0, 1]})
            return
        if walls and walls[0][0] < 0.8 and not self.table(n):
            d, axis, side = walls[0]
            move = [0, 0, 0, 0, 1]
            move[axis] = side * (d - 0.01)
            self.add("altura", n, f"Está no ar, sem nada segurando: {where}.", f"Encostar na parede: andar {cm(d)}, na mesma altura.",
                     {m: move for m in s.inside(n, 0.02)})
            return
        spot = self.table(n)
        if over and air < 0.3:
            self.add("altura", n, f"Está {cm(air)} acima do móvel, sem encostar nele.", f"Descer {cm(air)}.", {n: [0, -air, 0, 0, 1]})
        elif spot:
            self.add("altura", n, f"Está no ar, a {cm(air)} do piso e a {cm(spot[4])} {of(spot[5])}.",
                     f"Pôr em cima {of(spot[5])}: andar {cm(spot[3])} para o lado{f' e descer {cm(-spot[1])}' if spot[1] < -0.02 else f' e subir {cm(spot[1])}' if spot[1] > 0.02 else ''}.",
                     {m: [*spot[:3], 0, 1] for m in s.inside(n, 0.02)})
        else:
            self.add("altura", n, f"Está no ar, a {cm(air)} do que tem embaixo.", f"Descer {cm(air)}, até apoiar.", {n: [0, -air, 0, 0, 1]})

    def table(self, n):
        """Movel com tampo na mesma altura, a menos de 60 cm: (dx, dy, dz, andar, distancia, nome)."""
        s, b = self.s, self.s.box[n]
        mid, half = (b[:3] + b[3:]) / 2, (b[3:] - b[:3]) / 2
        best = None
        for i in s.near(b, 0.6):
            k = s.owner.get(i)
            if i >= s.models or k is None or k == n or s.kind[k] not in ("Mesa", "Estante", "Arquivo de aço"):
                continue
            o = s.b[i]
            goal = np.array([np.clip(mid[a], o[a] + half[a] + 0.12, o[a + 3] - half[a] - 0.12) if o[a + 3] - o[a] > 2 * half[a] + 0.24 else (o[a] + o[a + 3]) / 2 for a in (0, 2)])
            surface = s.heights(goal[None], b[1] + 0.5, set(s.parts[n]), [i])[0][0]
            step = goal - mid[[0, 2]]
            gap = float(np.linalg.norm(np.maximum(0, np.maximum(o[:3] - b[3:], b[:3] - o[3:]))[[0, 2]]))
            if surface > -9 and abs(surface - b[1]) < 0.5 and (best is None or np.hypot(*step) < best[3]):
                best = step[0], surface - b[1], step[1], float(np.hypot(*step)), gap, s.objects[k]["n"]
        return best

    def shelves(self):
        """Fileira de livros que atravessa a tabua da estante."""
        s, work = self.s, collections.defaultdict(list)
        for n, kind in enumerate(s.kind):
            if kind != "Livros" or s.box[n] is None:
                continue
            mid = (s.box[n][:3] + s.box[n][3:]) / 2
            host = next((i for i in s.near(np.array([*mid, *mid])) if i < s.models and i in s.owner and s.kind[s.owner[i]] == "Estante"), None)
            if host is not None:
                work[host].append(n)
        for host, books in work.items():
            x, z = [np.mean([(s.box[n][a] + s.box[n][a + 3]) / 2 for n in books]) for a in (0, 2)]
            levels, top = [], 99.0
            while (top := s.heights(np.array([[x, z]]), top - 0.01, (), [host])[0][0]) > -9:
                levels.append(float(top))
            # Tabua = dois niveis colados (face de cima e de baixo); sobra a face de cima e o vao ate a proxima.
            tops = [y for i, y in enumerate(levels) if i == 0 or levels[i - 1] - y > 0.08][::-1]
            free = [(a, min(y for y in levels if y > a + 0.02) - a) for a in tops[:-1]]
            bad = [n for n in books if any(s.box[n][1] + 0.02 < y < s.box[n][4] - 0.02 for y in levels) or min(abs(s.box[n][1] - a) for a, _ in free) > REST]
            for n in sorted(bad, key=lambda n: s.box[n][1]):
                base, tall = s.box[n][1], s.box[n][4] - s.box[n][1]
                board, room = min(free, key=lambda q: abs(q[0] - base))
                free.remove((board, room))
                scale = min(1, round((room - 0.02) / tall, 2))
                self.add("altura", n, f"As fileiras de {cm(tall)} são mais altas que o vão da estante e atravessam as tábuas.",
                         "Usar fileiras mais baixas, como nas outras estantes do prédio, cada uma apoiada na sua tábua.",
                         {n: [0, board - base, 0, 0, scale]}, group="estantes")

    # ------------------------------------------------------------------ janelas
    def windows(self):
        s = self.s
        frames = [n for n, k in enumerate(s.kind) if k == "Moldura de janela" and s.box[n] is not None]
        for g in [i for i, f in enumerate(s.form) if f == "glass"]:
            pane = s.b[g]
            thin = 0 if pane[3] - pane[0] < pane[5] - pane[2] else 2
            wide = 2 - thin
            area = (pane[wide + 3] - pane[wide]) * (pane[4] - pane[1])
            own = [n for n in frames if np.all(s.box[n][:3] <= pane[3:] + 0.1) and np.all(s.box[n][3:] >= pane[:3] - 0.1)]
            wall, front = 0, []
            for i in s.near(pane, 0.6):
                o, n = s.b[i], s.owner.get(i)
                away = max(o[thin] - pane[thin + 3], pane[thin] - o[thin + 3])
                cover = (min(pane[wide + 3], o[wide + 3]) - max(pane[wide], o[wide])) * (min(pane[4], o[4]) - max(pane[1], o[1])) / area
                if i == g or cover < 0.03 or min(pane[wide + 3], o[wide + 3]) <= max(pane[wide], o[wide]) or min(pane[4], o[4]) <= max(pane[1], o[1]):
                    continue
                if n is None:
                    if s.form[i] == "wall" and away < 0.1:
                        wall = max(wall, cover)
                    continue
                # Tabuas pregadas de proposito, e chapas de sujeira sobre a fachada inteira.
                board = "AbandonedFacadeDetails" in s.raw[i]["path"] or max(o[3:] - o[:3]) > 10
                if board or n in own or s.kind[n] in ("Moldura de janela", "Persiana", *LEAFY) or away > (0.6 if i < s.models else 0.3) or s.objects[n]["n"] == "Peça da escada" and o[4] - o[1] > 1:
                    continue
                if cover < 0.1 and s.kind[n] not in ("Placa e letreiro", *FIXED):
                    continue  # mesa ou luminaria encostada embaixo da janela e normal
                front.append((cover, n, i))
            done = set()
            for cover, n, i in sorted(front, reverse=True):
                if n not in done:
                    done |= self.covered(n, i, pane, wide, cover)
            if wall and own:
                fixing = s.objects[own[0]]["l"] == sketch.U
                self.add("janela", own[0], f"Uma parede corta a janela: {wall:.0%} do vidro tem parede atrás.", "Andar com a janela até o vidro ficar livre.",
                         {k: [0, 0, 0, 0, 1] for k in own}, status="fixing" if fixing else "", why="Já aprovado, em correção no jogo." if fixing else "", name="Janela")

    def covered(self, n, i, pane, wide, cover):
        """Menor deslocamento que solta o vidro, sem bater em nada e com parede atras."""
        s, thin = self.s, 2 - wide
        pieces, b = [], s.b[i]
        whole = s.box[n][3:] - s.box[n][:3]
        if s.kind[n] in FIXED and np.prod(whole) > 3 * np.prod(b[3:] - b[:3]):  # esta soldada num objeto maior: mexe apenas nesta peca
            pieces = [k for k in s.parts[n] if np.all(s.b[k][:3] > b[:3] - 0.15) and np.all(s.b[k][3:] < b[3:] + 0.15)]
            group = [k for k, o in enumerate(s.box) if o is not None and s.kind[k] == "Placa e letreiro" and np.all((o[:3] + o[3:]) / 2 > b[:3] - 0.1) and np.all((o[:3] + o[3:]) / 2 < b[3:] + 0.1)]
        else:
            group = s.inside(n)
            b = np.concatenate([np.min([s.box[k][:3] for k in group], 0), np.max([s.box[k][3:] for k in group], 0)])
        skip = {k for m in (n, *group) for k in s.parts[m]}
        options = []
        for axis in (1, wide):
            for step in (pane[axis] - 0.18 - b[axis + 3], pane[axis + 3] + 0.18 - b[axis]):
                move = np.zeros(3)
                move[axis] = step
                low_sign = group and s.kind[group[-1]] == "Placa e letreiro" and axis == 1 and step < 0  # placa no rodape ninguem le
                if (axis != 1 or b[4] - b[1] < 2) and not low_sign:
                    spot = b + np.tile(move, 2)
                    options.append((not self.clear(spot, skip, thin, 1 if b[thin] > pane[thin] else -1), not self.backed(spot, thin, wide), abs(step), tuple(move)))
        *_, size, move = min(options)
        way = "Subir" if move[1] > 0 else "Descer" if move[1] < 0 else "Andar para o lado"
        sign = next((s.objects[k]["n"] for k in group if s.kind[k] == "Placa e letreiro"), "")
        name = f"Placa “{sign}”" if sign else "Pilar da fachada" if pieces else "Caixa na fachada" if s.kind[n] == "Fachada" else s.objects[n]["n"]
        self.add("janela", n, f"Passa na frente da janela e tapa {cover:.0%} do vidro.", f"{way} {cm(size)}, até soltar o vidro.",
                 {k: [*move, 0, 1] for k in group}, name=name, pieces=pieces,
                 face=[*((b[:3] + b[3:]) / 2)[[0, 2]], *(np.eye(3)[thin] * (1 if b[thin] > pane[thin] else -1))[[0, 2]]], shift=move)
        return {n, *group}

    def clear(self, b, skip, thin, side):
        """Nada passa mais que 8 cm a frente da peca; a parede em que ela encosta nao conta."""
        for i in self.s.near(b):
            o = self.s.b[i]
            ahead = o[thin + 3] - b[thin + 3] if side > 0 else b[thin] - o[thin]
            if i not in skip and ahead > 0.08 and np.sum(np.minimum(o[3:], b[3:]) - np.maximum(o[:3], b[:3]) > 0.02) >= 2:
                return False
        return True

    def backed(self, b, thin, wide):
        """Continua com parede inteira atras depois de andar?"""
        s, low, high = self.s, b[:3].copy(), b[3:].copy()
        low[thin] -= 0.2
        high[thin] += 0.2
        walls = [s.b[i] for i in s.near(np.array([*low, *high])) if i >= s.models and sketch.classify(s.b[i]) == "wall"]
        spots = [(u, y) for u in np.linspace(b[wide], b[wide + 3], 9) for y in np.linspace(b[1], b[4], 4)]
        return all(any(w[wide] <= u <= w[wide + 3] and w[1] <= y <= w[4] for w in walls) for u, y in spots)

    # ------------------------------------------------------------------ portas
    def doors(self):
        s, ready = self.s, []
        leaves = {n: s.objects[n] for n, k in enumerate(s.kind) if k == "Porta" and s.box[n] is None}
        for door in s.data["doors"]:
            at, yaw = np.array(door["at"], float), door["yaw"]
            along, swing = np.array([np.cos(yaw), -np.sin(yaw)]), np.array([np.sin(yaw), np.cos(yaw)])
            n = next((k for k, o in leaves.items() if o["n"] == "Porta: " + door["label"] and self.is_at(o, at, along, swing)), None)
            if n is None or not door["visible"] or door["id"] in CLOSED_DOORS:
                continue
            blocked = self.behind(at, along, swing)
            if blocked:  # porta de transicao: nao abre para lugar nenhum
                continue
            ready.append((at, along, swing, n))
            hits, other = self.arc(at, along, swing), self.arc(at, along, -swing)
            inner, outer = self.room(at + [swing[0], 0.1, swing[1]]), self.room(at - [swing[0], -0.1, swing[1]])
            face = [at[0], at[2], swing[0], swing[1]]
            flip = {n: [-1.45 * swing[0], 0, -1.45 * swing[1], 0, 1]}
            for k in hits:
                target = "em: " + s.objects[k]["n"].lower() if k is not None else "na parede"
                self.add("porta", n, f"Ao abrir, a folha bate {target}.", "Abrir para o outro lado." if not other else "Afastar o que está no caminho da folha.",
                         flip if not other else None, story=False, face=face)
            if inner in CORRIDORS and outer not in CORRIDORS and not re.search("[Ee]scad|Lance|^$", outer):
                self.add("porta", n, f"Abre para dentro do corredor, e a folha aberta toma {self.share(inner, turn_of(at) @ [swing[0], 0, swing[1]]):.0%} da largura.",
                         f"Abrir para dentro da sala ({outer})." if not other else f"Abrir para dentro da sala ({outer}), afastando {s.objects[other[0]]['n'].lower() if other[0] is not None else 'a parede'}.",
                         flip, story=False, why=DOOR_WHY, face=face)
        # Duas folhas que se cruzam em algum ponto do giro.
        sweep = [(a, r) for a in np.linspace(0, np.pi / 2, 10) for r in (0.5, 0.8, 1.1, 1.45)]
        area = lambda d: np.array([d[0][[0, 2]] - 0.75 * d[1] + r * (np.cos(a) * d[1] + np.sin(a) * d[2]) for a, r in sweep])
        for i, one in enumerate(ready):
            for two in ready[:i]:
                if abs(one[0][1] - two[0][1]) < 1 and np.linalg.norm(one[0] - two[0]) < 3 and np.min(np.linalg.norm(area(one)[:, None] - area(two)[None], axis=2)) < 0.1:
                    self.add("porta", one[3], f"Ao abrir, bate na outra: {s.objects[two[3]]['n'].lower()}.", "Abrir uma delas para o outro lado.", None,
                             story=False, face=[one[0][0], one[0][2], *one[2]])

    def share(self, room, way):
        """Parte da largura da sala que a folha de 1,45 m ocupa."""
        r = next(q["r"] for q in self.rooms if q["n"] == room)
        return 1.45 / (r[2] - r[0] if abs(way[0]) > 0.5 else r[3] - r[1])

    def is_at(self, o, at, along, swing):
        _, turn, move = mapa_objetos.zone(at[0], at[2])
        hinge = turn @ (at + np.array([-0.75 * along[0] + 0.72 * swing[0], 0, -0.75 * along[1] + 0.72 * swing[1]])) + move
        return all(o["b"][k] - 0.1 <= hinge[k] <= o["b"][k + 3] + 0.1 for k in range(3))

    def room(self, p):
        level, turn, move = mapa_objetos.zone(p[0], p[2])
        level = (sketch.U if p[1] > 3.9 else sketch.G) if level is None else level
        q = turn @ p + move
        return next((r["n"] for r in self.rooms if r["l"] == level and r["r"][0] <= q[0] <= r["r"][2] and r["r"][1] <= q[2] <= r["r"][3]), "")

    def cloud(self, i, low, high):
        points, faces = self.s.mesh(i)
        if i >= self.s.models:
            grid = np.stack(np.meshgrid(*[np.linspace(-.5, .5, n) for n in (15, 7, 15)]), -1).reshape(-1, 3)
            points = grid * self.s.raw[i]["size"] @ np.array(self.s.raw[i]["basis"]) + self.s.raw[i]["center"]
        elif len(faces) < 40000:
            points = np.concatenate([points, points[faces].mean(1)])
        return points[(points[:, 1] > low) & (points[:, 1] < high)]

    def around(self, at):
        for i in self.s.near(np.array([at[0] - 2, at[1] + 0.05, at[2] - 2, at[0] + 2, at[1] + 2.3, at[2] + 2])):
            n = self.s.owner.get(i)
            sheet = max(self.s.b[i][3:] - self.s.b[i][:3]) > 10 and n is not None
            if not sheet and (n is None or self.s.kind[n] not in ("Acabamento de parede", "Moldura de janela", "Corrimão e escada")):
                yield i, n

    def behind(self, at, along, swing):
        """A parede e inteira no vao da porta?"""
        for i, n in self.around(at):
            if n is None and self.s.form[i] == "wall":
                q = self.cloud(i, at[1] + 0.05, at[1] + 2)[:, [0, 2]] - at[[0, 2]]
                if len(q) and np.any((abs(q @ swing) < 0.35) & (abs(q @ along) < 0.6)):
                    return True
        return False

    def arc(self, at, along, swing):
        """Objetos (ou None = parede) dentro do quarto de circulo que a folha varre."""
        out = []
        for i, n in self.around(at):
            if n is None and self.s.form[i] != "wall":
                continue
            q = self.cloud(i, at[1] + 0.05, at[1] + 2.3)[:, [0, 2]] - (at[[0, 2]] - 0.75 * along)
            if len(q) and np.any((q @ swing > 0.13) & (q @ along > 0.03) & (np.hypot(*q.T) < 1.42)) and n not in out:
                out.append(n)
        return out

    # ------------------------------------------------------------------ um dentro do outro
    def crossing(self):
        s = self.s
        solid = [(n, i) for n, k in enumerate(s.kind) if s.box[n] is not None and k not in FIXED | LEAFY | {"Livros", "Câmera", "Relógio"} and "Luz" not in k
                 for i in s.parts[n] if i < s.models or max(s.raw[i]["size"]) > 0.3]
        for x, (n, i) in enumerate(solid):
            a = s.b[i]
            for m, j in solid[:x]:
                b = s.b[j]
                if n == m or np.any(np.minimum(a[3:], b[3:]) - np.maximum(a[:3], b[:3]) < 0.02):
                    continue
                if any(np.all(p[:3] > q[:3] - 0.06) and np.all(p[3:] < q[3:] + 0.06) for p, q in ((a, b), (b, a))):
                    continue  # guardado dentro do outro
                over, axis = depth(s.solid(i), s.solid(j))
                if over > (0.05 if i < s.models and j < s.models else 0.1) and s.enters(i, j) and s.enters(j, i):
                    self.part(n, m, over, axis)
            for j in s.near(a):
                b = s.b[j]
                if s.form[j] == "wall" and b[4] - b[1] > 1:
                    over, axis = depth(s.solid(i), s.solid(j))
                    if over > 0.1:
                        self.through(n, i, b, over)

    def part(self, n, m, over, axis):
        s = self.s
        for who, way in ((n, axis), (m, -axis)):
            move, group = way * (over + 0.01), s.inside(who, 0)
            skip = {i for k in (*group, n, m) for i in s.parts[k]}
            if s.free(s.box[who] + np.tile(move, 2), skip):
                break
        other = m if who == n else n
        self.add("cruza", who, f"Entra {cm(over)} dentro de {'outra ' if s.kind[n] == s.kind[m] else ''}{s.objects[other]['n'].lower()}.",
                 f"Afastar {cm(over + 0.01)}{', com o que está dentro dela' if len(group) > 1 else ''}.", {k: [*move, 0, 1] for k in group})

    def through(self, n, i, wall, over):
        s, b = self.s, self.s.box[n]
        axis = 0 if wall[3] - wall[0] < wall[5] - wall[2] else 2
        size, mid = b[3:] - b[:3], (b[:3] + b[3:]) / 2
        side = 1 if mid[axis] > (wall[axis] + wall[axis + 3]) / 2 else -1
        face = wall[axis + 3] if side > 0 else wall[axis]
        turned = size[2 - axis] < size[axis] - 0.1 and b[1] > 0.3  # preso na parede pela ponta: esta de lado
        move = [0, 0, 0, 90 if turned else 0, 1]
        move[axis] = face + side * (size[2 - axis] if turned else size[axis]) / 2 - mid[axis]
        self.add("cruza", n, f"Está de lado e entra {cm(over)} na parede." if turned else f"Entra {cm(over)} na parede.",
                 "Girar para ficar chapado na parede." if turned else f"Afastar {cm(over)} da parede.", {n: move})

    def twins(self):
        """Mesmo modelo duas vezes no mesmo ponto."""
        s = self.s
        for i in range(s.models):
            for j in range(i):
                a, b = s.raw[i], s.raw[j]
                # A cadeira da sala de reunioes e dupla de proposito: uma copia so a camera ve (camera_chair em second_floor.gd).
                if a["asset"] != b["asset"] or np.abs(np.subtract(a["origin"], b["origin"])).max() > 0.05 or "SecondFloor" in a["path"] and "SchoolChair" in a["asset"]:
                    continue
                n = s.owner.get(i, s.owner.get(j))
                if n is not None:
                    self.add("cruza", n, "Existem dois iguais no mesmo lugar.", "Apagar um dos dois.")

    def signs(self):
        """Placa (aged_sign.gd) com o fundo claro dentro de outra peca: o texto some."""
        s = self.s
        for n, kind in enumerate(s.kind):
            plates = [i for i in s.parts[n] if s.raw[i].get("maker") == "aged_sign"] if s.box[n] is not None else []
            if not plates:
                continue
            b = s.b[max(plates, key=lambda i: np.prod(np.sort(s.b[i][3:] - s.b[i][:3])[1:]))]
            mid = (b[:3] + b[3:]) / 2
            for i in s.near(np.array([*mid, *mid])):
                size = np.sort(s.b[i][3:] - s.b[i][:3])
                if i >= s.models and i not in s.parts[n] and size[0] > 0.02 and size[2] < 5 and self.s.raw[i].get("maker") != "aged_sign":
                    self.add("placa", n, "A placa está enfiada dentro de outra peça, e o texto não aparece inteiro.", "Trazer a placa para a frente.")
                    break

    # ------------------------------------------------------------------ passagem
    def ground(self, x0, z0, x1, z1, y, cell):
        """Grade do piso com a distancia ate o que e fixo e ate cada movel que o corpo do jogador encontra."""
        xs, zs = np.meshgrid(np.arange(x0, x1, cell), np.arange(z0, z1, cell), indexing="ij")
        fixed, blockers = np.full(xs.shape, 9.0), []
        for c in self.s.data["colliders"]:
            b = np.array(sketch.bounds(c))
            if b[4] < y + 0.3 or b[1] > y + 1.6 or b[0] > x1 or b[3] < x0 or b[2] > z1 or b[5] < z0:
                continue
            basis = np.array(c["basis"], float)
            scale = np.linalg.norm(basis, axis=1)
            flat = [k for k in range(3) if abs(basis[k][1]) < 0.5 * scale[k]][:2]
            away = np.hypot(*(np.maximum(abs((xs - c["center"][0]) * basis[k][0] + (zs - c["center"][2]) * basis[k][2]) / scale[k] - c["size"][k] * scale[k] / 2, 0) for k in flat))
            if b[4] > y + 2.3 or max(b[3] - b[0], b[5] - b[2]) > 3:
                fixed = np.minimum(fixed, away)
            else:
                blockers.append((b, away))
        return xs, zs, fixed, blockers

    def passages(self, cell=0.1):
        """Onde o jogador chegaria com folga sem os moveis e nao chega com eles."""
        for y, x0, z0, x1, z1 in ((0, -8, -14, 8, 12), (4.2, -8, -14, 8, 10), (sketch.TOP, -8, -14, 8, 8), (0, -169, -20, -151, 8)):
            xs, zs, fixed, blockers = self.ground(x0, z0, x1, z1, y, cell)
            free = np.min([fixed, *(a for _, a in blockers)], 0) > TIGHT
            label, bare = self.areas(free), self.areas(fixed > TIGHT)
            sizes = np.bincount(label[label > 0], minlength=2)
            for k in np.flatnonzero(sizes * cell * cell > 0.7):
                # A mesma area sem moveis tem uma parte maior: o movel e que fecha.
                whole = free & (bare == np.bincount(bare[label == k]).argmax())
                main = np.unique(label[whole])[sizes[np.unique(label[whole])].argmax()] if k else k
                if sizes[main] > sizes[k]:
                    spot, rest = (np.stack([xs[label == q], zs[label == q]], 1) for q in (k, main))
                    self.tight(spot, rest, y, sizes[k] * cell * cell)

    def tight(self, spot, rest, y, area, cell=0.04):
        """Mede a folga de perto e procura o menor passo de um movel que abra 75 cm."""
        s, mid, low = self.s, spot.mean(0), spot.min(0) - 1.2
        xs, zs, fixed, blockers = self.ground(*low, *(spot.max(0) + 1.2), y, cell)
        now = np.min([fixed, *(a for _, a in blockers)], 0)
        cells, side = [], fixed > TIGHT
        for points in (spot, rest):  # o ponto mais folgado de cada lado, sem parede no meio
            at = np.round((points - low) / cell).astype(int)
            at = at[np.all((at >= 0) & (at < now.shape), 1)]
            at = at[side[tuple(at.T)] > 0]
            if not len(at):
                return
            cells.append(tuple(at[now[tuple(at.T)].argmax()]))
            side = self.areas(side, cells[0])

        def reach(space, body):
            label = self.areas(space > body, cells[0])
            return label[cells[0]] == label[cells[1]] > 0

        gap = 2 * next((r for r in np.arange(0.4, 0, -0.01) if reach(now, r)), 0) + cell  # a grade mede ate uma celula a menos
        if gap >= 2 * TIGHT:
            return  # de perto passa: era so a grade grossa
        size = f"{str(round(area, 1)).replace('.', ',')} m² da sala"
        what = (f"Passagem apertada: sobram {cm(gap)}, e o corpo do jogador ocupa {cm(2 * BODY)}. É o único caminho para {size}." if gap > 2 * BODY else
                f"Fecha a passagem: sobram {cm(gap)}, e o corpo do jogador ocupa {cm(2 * BODY)}. Não dá para chegar a {size}.")
        near = sorted(range(len(blockers)), key=lambda q: np.hypot(*(np.clip(mid, blockers[q][0][[0, 2]], blockers[q][0][[3, 5]]) - mid)))[:5]
        owner = [min((n for n in range(len(s.box)) if s.box[n] is not None and s.kind[n] not in FIXED), key=lambda n: abs(s.box[n] - blockers[q][0]).sum()) for q in near]
        for steps in range(2, 21, 2):
            for q, n in zip(near, owner):
                others, group = np.min([fixed, *(a for j, (_, a) in enumerate(blockers) if j != q)], 0), self.carried(n)
                for axis, way in ((0, 1), (0, -1), (1, 1), (1, -1)):
                    move = np.zeros(3)
                    move[2 * axis] = way * steps * cell
                    if s.free(s.box[n] + np.tile(move, 2), {k for m in group for k in s.parts[m]}) and reach(np.minimum(others, np.roll(blockers[q][1], way * steps, axis)), WIDE):
                        self.add("passagem", n, what, f"Afastar {cm(steps * cell)}: a passagem fica com {cm(2 * WIDE)}.", {m: [*move, 0, 1] for m in group})
                        return
        self.add("passagem", owner[0], what, "Rearrumar os móveis daqui até sobrar 75 cm para passar.")

    def carried(self, n):
        """O objeto e o que esta apoiado nele."""
        s, b = self.s, self.s.box[n]
        return [n] + [m for m, o in enumerate(s.box) if o is not None and m != n and s.kind[m] not in FIXED and np.all((o[:3] + o[3:])[[0, 2]] / 2 > b[[0, 2]])
                      and np.all((o[:3] + o[3:])[[0, 2]] / 2 < b[[3, 5]]) and b[1] + 0.1 < o[1] < b[4] + 0.1]

    @staticmethod
    def areas(free, seed=None):
        """Numera as areas ligadas (ou so a que contem `seed`)."""
        label, count = np.zeros(free.shape, int), 0
        left = free.copy()
        for seed in [seed] if seed else zip(*np.nonzero(free)):
            if not left[seed]:
                continue
            count += 1
            stack = [seed]
            left[seed] = False
            while stack:
                i, j = stack.pop()
                label[i, j] = count
                for u, v in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                    if 0 <= u < free.shape[0] and 0 <= v < free.shape[1] and left[u, v]:
                        left[u, v] = False
                        stack.append((u, v))
        return label


def starts(table, key):
    return next((v for k, v in table.items() if key.startswith(k)), None)


def review(data, collected):
    """Lista de achados. Tira de `collected` as referencias que so serviam para medir."""
    chosen = {e["agora"] for e in json.loads(CHOSEN.read_text(encoding="utf-8")).values()} if CHOSEN.exists() else set()
    found = [f for f in Review(data, collected).found if f["k"] != "altura" or not all(collected["objects"][n]["id"] in chosen for n in f["o"])]
    for f in found:
        if reason := starts(WAITING, f["id"]):
            f["st"], f["why"] = "espera", reason[0]
            if len(reason) > 1:
                f["fix"], f["to"] = reason[1], [reason[2]]
    for o in collected["objects"]:
        o.pop("raw", None)
    ids = [f["id"] for f in found]
    assert len(set(ids)) == len(ids), "codigo repetido na revisao"
    return found


def remember(before):
    """Guarda os achados da medicao de antes que tem texto em FEITO, com a caixa de cada objeto."""
    collected = mapa_objetos.collect(before)
    kept = []
    for f in review(before, collected):
        if f["st"]:
            continue
        did = starts(FEITO, f["id"])
        assert did, f"corrigido sem texto em FEITO: {f['id']}"
        turned = {q[3] for q in f["to"]} - {0}
        moved = [collected["objects"][n] for n in f["o"]]
        if len(did) > 2:
            moved = [o for o in collected["objects"] if (o["l"], o["r"]) == (f["l"], f["r"]) and collected["types"][o["t"]][0] == did[2]]
        kept.append({k: f[k] for k in ("id", "k", "l", "r", "n", "what", "v", "at")} | dict(did=did[0], now=did[1], turn=min(turned, default=0),
                    was=[dict(n=o["n"], t=o["t"], b=o["b"]) for o in moved]))
    DONE.write_text(json.dumps(kept, ensure_ascii=False, indent=1), encoding="utf-8")
    return kept


def done(collected):
    """Corrigidos, com o objeto de hoje e o deslocamento ate onde ele estava."""
    out, objects = [], collected["objects"]
    for f in json.loads(DONE.read_text(encoding="utf-8")) if DONE.exists() else []:
        used, back = [], []
        for w in f["was"]:
            mid = [(w["b"][k] + w["b"][k + 3]) / 2 for k in range(3)]
            away = lambda n: math.dist(mid, [(objects[n]["b"][k] + objects[n]["b"][k + 3]) / 2 for k in range(3)])
            same = [n for n, o in enumerate(objects) if o["t"] == w["t"] and o["n"] == w["n"] and n not in used]
            assert same, f"objeto corrigido sumiu do jogo: {f['id']}"
            n = min(same, key=away)
            assert away(n) < 3.2, f"objeto corrigido foi parar longe: {f['id']}"
            b = objects[n]["b"]
            used.append(n)
            back.append([round(mid[k] - (b[k] + b[k + 3]) / 2, 3) for k in range(3)] + [-f["turn"], round((w["b"][4] - w["b"][1]) / max(b[4] - b[1], 1e-3), 2)])
        out.append({k: f[k] for k in ("id", "k", "l", "r", "n", "what", "did", "now", "v", "at")} | dict(st="feito", o=used, to=back))
    return out


def selfcheck(data):
    """Defeitos plantados numa copia da medicao tem de aparecer como achados novos."""
    def keys(d):
        with contextlib.redirect_stdout(io.StringIO()):
            return {(f["k"], f["n"], f["id"]) for f in review(d, mapa_objetos.collect(d))}

    broken = copy.deepcopy(data)
    pick = lambda part, room: next(m for m in broken["models"] if part in m["asset"] and room(m["origin"]))
    archive = next(d for d in broken["doors"] if d["id"] == "archive")["at"]
    ground = lambda at: abs(at[0]) < 9 and at[1] < 2
    printer = pick("office_printer", lambda at: True)
    cabinet, box = pick("drawer_cabinet", ground), pick("cardboard_box", ground)
    for key in ("min", "origin"):
        printer[key][1] += 0.5
        away = np.subtract(cabinet[key], cabinet["origin"])
        cabinet[key] = [*(np.add([archive[0] + 0.9, cabinet["origin"][1], archive[2]], away))]
    broken["models"].append(copy.deepcopy(box))
    broken["colliders"].append(dict(path="teste", center=[archive[0] + 0.75, 1, archive[2]], size=[0.3, 2, 2.6], basis=np.eye(3).tolist()))
    fresh = keys(broken) - keys(data)
    for name, found in (("impressora erguida 50 cm", lambda k: k[:2] == ("altura", "Impressora")), ("arquivo de aço no giro da porta", lambda k: k[0] == "porta" and "rquivo" in k[1] and "hist" not in k[1]),
                        ("caixa repetida", lambda k: k[:2] == ("cruza", "Caixa de papelão")), ("passagem fechada", lambda k: k[0] == "passagem")):
        assert any(map(found, fresh)), f"nao achou: {name}"


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    keep = "--guardar" in sys.argv
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
    measured = json.loads((pathlib.Path(paths[0]) if paths else sketch.ROOT / ".local/map-export.json").read_text(encoding="utf-8"))
    if keep:
        print(f"{len(remember(measured))} corrigidos guardados em {DONE}")
        sys.exit()
    selfcheck(measured)
    for f in review(measured, mapa_objetos.collect(measured)):
        print(f"[{f['st'] or 'decidir'}] {f['id']}\n    {f['n']} · {f['r']} · andar {f['l']} · {len(f['o'])} objeto(s)\n    {f['what']}\n    -> {f['fix'] or f['why']} {f['to'][:1]}")
