"""Gera docs/mapa/mapa.html a partir de .local/map-export.json.

1. tools/godot.ps1 -Mode mapa      (mede o mapa montado, em segundo plano)
2. python tools/mapa_sketch.py     (gera o sketch)

"Mapa atual" e o medido. "Minha ideia" e o medido com as trocas de propose();
as rotas dos capitulos sao calculadas andando pela planta (mapa_rotas.py), entao
uma parede que feche a historia derruba o gerador. Nada aqui altera o jogo. Eixos: x+ = leste, z+ = sul (rua), y = altura.
"""
import json
import math
import pathlib

import mapa_objetos
import mapa_rotas
import mapa_trancas

ROOT = pathlib.Path(__file__).resolve().parent.parent
FURNITURE = ("desk", "shelf_worn", "chair", "cabinet", "bench", "plant", "printer", "cardboard", "crt")
# Niveis: 0 terreo, 1 segundo andar, 2 subsolo, 3 pavimento sem registro, 4 telhado
G, U, SUB, REC, ROOF = range(5)
TOP, DEEP = 8.4, -6.3  # pisos do 3o andar e do subsolo na ideia


def bounds(mesh):
    c, s, b = mesh["center"], mesh["size"], mesh["basis"]
    half = [sum(abs(b[j][i]) * s[j] / 2 for j in range(3)) for i in range(3)]
    return [c[i] - half[i] for i in range(3)] + [c[i] + half[i] for i in range(3)]


def box(kind, level, x0, y0, z0, x1, y1, z1):
    return {"k": kind, "l": level, "b": [round(v, 2) for v in (x0, y0, z0, x1, y1, z1)]}


def classify(b):
    """wall / floor / glass / step, ou None para detalhe que nao e estrutura."""
    sx, sy, sz = b[3] - b[0], b[4] - b[1], b[5] - b[2]
    thin, wide = min(sx, sz), max(sx, sz)
    # Abaixo de 1 cm e vidro de quadro na parede, nao janela.
    if 0.01 <= thin <= 0.03 and 1.2 <= sy <= 1.9 and wide >= 0.8:
        return "glass"
    if abs(sy - 0.2) < 0.02 and abs(sx - 2.1) < 0.15 and sz < 0.6 or abs(sy - 0.2) < 0.02 and abs(sz - 2.1) < 0.15 and sx < 0.6:
        return "step"
    if sy <= 0.35 and thin >= 0.9:
        return "floor"
    lambri = thin > 0.2 and sy < 1.1 and abs(sy - 0.85) > 0.02
    if 0.14 <= thin <= 0.42 and wide >= 0.25 and sy >= 0.34 and not lambri:
        return "wall"
    return None


def measured(data):
    out, seen = [], set()

    def add(kind, level, b):
        item = box(kind, level, *b)
        key = (kind, level, *item["b"])
        if key not in seen:
            seen.add(key)
            out.append(item)

    for mesh in data["meshes"]:
        b, path = bounds(mesh), mesh["path"]
        cx, cz = mesh["center"][0], mesh["center"][2]
        kind = classify(b)
        if kind is None:
            continue
        if "Subsolo/" in path and cz < 40:
            # A porta fica na parede do almoxarifado, virada para leste:
            # "em frente" no subsolo (-z) e leste (+x) no predio.
            x0, x1, z0, z1 = b[0] + 160, b[3] + 160, b[2], b[5]
            if kind == "floor" and b[1] > 2.5 and b[4] > 2.9 and abs(b[1] - 6.1) > 0.3:
                continue
            add(kind, SUB, (9.56 - z1, b[1] - 6.3, x0 - 4, 9.56 - z0, b[4] - 6.3, x1 - 4))
        elif "PesquisaComportamental/" in path:
            # Entra pela galeria da escada de servico rumo ao norte.
            if kind == "floor" and b[1] > 2.5:
                continue
            add(kind, REC, (b[0] - 173, b[1] + 4.9, b[2] - 26.73, b[3] - 173, b[4] + 4.9, b[5] - 26.73))
        elif abs(cx) < 15 and -25 < cz < 12.3:
            if any(t in path for t in ("Facade", "Neglect", "RefInteracao", "FechamentoPesquisa")):
                continue
            if kind == "floor":
                top = b[4]
                if abs(b[1] - 3) < 0.02 or 7.15 < b[1] < 7.3:
                    add("ceil", G if b[1] < 4 else U, b)  # forro: so aparece andando por dentro
                    continue
                if top > 7.2:
                    if b[3] - b[0] > 15:
                        add("floor", ROOF, b)
                    continue
                if 0.5 < top < 2 or 2.2 < top < 4.15 or top < -0.05 or b[3] - b[0] > 30:
                    continue
                add("floor", U if top > 4 else G, b)
            elif kind == "step":
                add("step", G if b[4] <= 2.12 else U, b)
            elif b[4] <= 8 and b[1] < 7.2:
                low, high = b[1] < 3.0, b[4] > 4.9
                if low:
                    add(kind, G, (b[0], b[1], b[2], b[3], min(b[4], 4.0), b[5]))
                if high:
                    add(kind, U, (b[0], max(b[1], 4.2), b[2], b[3], min(b[4], 7.2), b[5]))
    # Faixa fechada entre o forro do terreo e a laje (docs/BUILDING_LAYOUT.md).
    for b in ((-8.1, 3, -14, -7.9, 3.9, 12), (7.9, 3, -14, 8.1, 3.9, 12), (-8, 3, 11.9, 8, 3.9, 12.1)):
        add("wall", G, b)
    for model in data["models"]:
        m, s = model["min"], model["size"]
        if 150 < m[0] < 170 and -14 < m[2] < 8 and any(t in model["asset"].lower() for t in FURNITURE):
            add("prop", REC, (m[0] - 173, m[1] + 4.9, m[2] - 26.73, m[0] + s[0] - 173, m[1] + s[1] + 4.9, m[2] + s[2] - 26.73))
        if abs(m[0]) < 15 and -25 < m[2] < 12 and any(t in model["asset"].lower() for t in FURNITURE):
            add("prop", U if m[1] > 4 else G, (*m, *(m[i] + s[i] for i in range(3))))
    return out


def walls(level, axis, at, a, b, y, doors=(), windows=()):
    """Parede com vaos de porta (1,5 x 2,5) e janela (largura; 0,85 a 2,65)."""
    out, cursor = [], a

    def piece(kind, p, q, y0, y1, half=0.1):
        if q - p > 0.01:
            c = (p, y0, at - half, q, y1, at + half) if axis == "x" else (at - half, y0, p, at + half, y1, q)
            out.append(box(kind, level, *c))

    gaps = [(d - 0.75, d + 0.75, 0, 2.5) for d in doors] + [(c - w / 2, c + w / 2, 0.85, 2.65) for c, w in windows]
    for p, q, low, high in sorted(gaps):
        piece("wall", cursor, p, y, y + 3)
        if low:
            piece("wall", p, q, y, y + low)
            piece("glass", p, q, y + low, y + high, 0.012)
        piece("wall", p, q, y + high, y + 3)
        cursor = q
    piece("wall", cursor, b, y, y + 3)
    return out


def flight(level, x, way, z0, z1, y, count=12):
    """Lance ao longo de x, igual aos da escada de servico (0,243 x 0,175)."""
    out = []
    for i in range(count):
        a, b = x + way * 0.2425 * i, x + way * 0.2425 * (i + 1)
        top = y + 0.175 * (i + 1)
        out.append(box("step", level, min(a, b), top - 0.2, z0, max(a, b), top, z1))
    return out


def stack_third(b):
    """Pesquisa medida, posta em cima do 2o andar. None = peca que a escada nova substitui."""
    x0, y0, z0, x1, y1, z1 = b["b"]
    x0, x1, y0, y1, z0, z1 = x0 + 13, x1 + 13, y0 + TOP - 4.9, y1 + TOP - 4.9, z0 + 26.73, z1 + 26.73
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    if z1 > 8.05 or b["k"] == "step":
        return None
    if b["k"] == "wall" and (cx < -7.8 or -1.7 < cx < -1.3 and -9.5 < cz < 0 or cz > 7.8):
        return None
    if b["k"] == "wall" and cx > 1.7 and x1 - x0 > 5 and (4.8 < cz < 5.2 or -10.2 < cz < -9.8):
        return None  # vaos sem uso: Observacao e Equipamentos crescem ate a fachada
    if b["k"] == "prop" and cx < -1.5 and -5 < z0 < -2:
        # O fundo do RH vira passagem: estante e gaveteiros andam para a frente.
        shift = 1.7 if cx < -5 and z0 < -3 else 1.75 if z0 < -4 else 1.6 if z0 < -3 else 0 if cx < -5 else 3.6
        z0, z1 = z0 + shift, z1 + shift
    return box(b["k"], REC, x0, y0, z0, x1, y1, z1)


def service_stairs():
    """Torre: o lance extra fica fechado atras da porta que surge no cap. 3."""
    new = [box("floor", U, -14.3, 4.05, -7.9, -8, 4.2, 3)]
    new += walls(U, "x", -7.8, -14.3, -8, 4.2, doors=(-8.8,))
    new += walls(U, "z", -14.35, -10.5, 3, 4.2, windows=((-9.2, 1.4),))
    new += flight(U, -9.2, -1, 0.6, 2.6, 4.2)
    new.append(box("floor", U, -14.2, 6.14, -5.15, -12.11, 6.3, 2.6))
    new += flight(REC, -12.11, 1, -5.15, -3.05, 6.3)
    new.append(box("floor", REC, -9.2, TOP - 0.16, -5.15, -7.9, TOP, -3.05))
    new += walls(REC, "x", -7.8, -14.3, -8, TOP) + walls(REC, "x", 3.1, -14.4, -7.92, TOP) + walls(REC, "z", -14.35, -7.8, 3.1, TOP)
    new.append(box("ceil", U, -14.4, 7.24, -10.6, -7.9, 7.44, -7.8))
    # Terreo: vao na laje, porta sob o lance superior e fechamento em volta.
    new.append(box("floor", G, -14.3, -0.16, -7.95, -8, 0, 3))
    new.append(box("floor", G, -9.4, -0.16, -10.5, -8, 0, -7.95))
    new.append(box("wall", G, -14.25, 0, -8.05, -9.4, 1.94, -7.9))
    # Descida em tres lances ate -6,3 m, dentro da mesma torre.
    new += flight(SUB, -12.31, 1, -10.05, -7.95, -2.1)
    new.append(box("floor", SUB, -14.2, -2.26, -10.05, -12.31, -2.1, -5.5))
    new += flight(SUB, -9.4, -1, -7.6, -5.5, -4.2)
    new.append(box("floor", SUB, -9.4, -4.36, -7.6, -8.1, -4.2, -3.1))
    new += flight(SUB, -12.31, 1, -5.2, -3.1, DEEP)
    new.append(box("floor", SUB, -14.3, DEEP - 0.2, -10.5, -8, DEEP, 3))
    for b in ((-14.45, -10.7, -14.25, 3.2), (-14.4, -10.7, -8, -10.5), (-14.4, 3, -8, 3.2)):
        new += [box("wall", SUB, b[0], DEEP, b[1], b[2], DEEP + 3, b[3]), box("wall", SUB, b[0], DEEP + 3, b[1], b[2], -0.16, b[3])]
    new.append(box("wall", SUB, -8.1, DEEP + 3, -10.5, -7.9, -0.16, 3))
    return new


def third_floor():
    """Passagem entre RH e Arquivo Historico, vinda da torre; sem vaos perdidos a leste."""
    new = walls(REC, "z", -8, -14, 8, TOP, doors=(-4.1,))
    new += walls(REC, "z", -1.5, -9.2, 0.8, TOP, doors=(-4.1, 0))
    new += walls(REC, "x", -3.2, -7.9, -1.6, TOP) + walls(REC, "x", 8, -8, 8, TOP)
    # Fechamento entre a laje do 2o andar e o piso do 3o, no recuo da fachada.
    for b in ((-8.1, -14, -7.9, 10), (7.9, -14, 8.1, 10), (-8, 9.9, 8, 10.1), (-8, -14.1, 8, -13.9), (-8, 7.9, 8, 8.1)):
        new.append(box("wall", U, b[0], 7.2, b[1], b[2], TOP if b[3] < 9 else 7.9, b[3]))
    new += [box("floor", REC, 1.5, TOP - 0.3, 5, 8, TOP, 8), box("floor", REC, 1.5, TOP - 0.3, -14, 8, TOP, -10)]
    new += [box("ceil", REC, -8, TOP + 3, -14, 8, TOP + 3.1, 8), box("ceil", REC, -14.4, TOP + 3, -7.9, -8, TOP + 3.1, 3.1)]
    # A torre sobe inteira: fecha a faixa entre a parede do 2o andar e a do 3o.
    for b in ((-14.45, -7.9, -14.25, 3.2), (-14.4, 3, -8, 3.2), (-14.4, -7.9, -8, -7.7)):
        new.append(box("wall", U, b[0], 7.2, b[1], b[2], TOP, b[3]))
    return new


def basement():
    """Mesmas salas do subsolo, encurtadas para caber embaixo do terreo."""
    new = [box("floor", SUB, -8, DEEP - 0.3, -14, 8, DEEP, 12), box("floor", SUB, -2.9, DEEP - 0.3, -24.2, 2.9, DEEP, -14)]
    new += walls(SUB, "z", -8, -14, 12, DEEP, doors=(-9,)) + walls(SUB, "z", 8, -14, 12, DEEP)
    new += walls(SUB, "x", -14, -8, 8, DEEP, doors=(0,)) + walls(SUB, "x", 12, -8, 8, DEEP)
    new += walls(SUB, "x", -24.3, -3, 3, DEEP) + walls(SUB, "z", -2.95, -24.3, -14, DEEP) + walls(SUB, "z", 2.95, -24.3, -14, DEEP)
    new += walls(SUB, "z", -1.5, -14, 4, DEEP, doors=(-11, -5, 1)) + walls(SUB, "z", 1.5, -14, 4, DEEP, doors=(-9, 0))
    new += walls(SUB, "x", 4, -8, 8, DEEP, doors=(0,))
    new += walls(SUB, "x", -8, -7.9, -1.6, DEEP) + walls(SUB, "x", -2, -7.9, -1.6, DEEP) + walls(SUB, "x", -4, 1.6, 7.9, DEEP)
    new += [box("ceil", SUB, -8, DEEP + 3, -14, 8, DEEP + 3.1, 12), box("ceil", SUB, -2.9, DEEP + 3, -24.2, 2.9, DEEP + 3.1, -14)]
    for x0, z0, x1, z1 in ((-1.5, -23.6, 1.5, -22.4), (-2.6, -18, -1.6, -15.8), (-7.6, 2.4, -5.4, 3.5), (3.5, -12.6, 6.9, -11.4), (-1, 9.2, 1, 10.3)):
        new.append(box("prop", SUB, x0, DEEP, z0, x1, DEEP + 1.1, z1))
    return new


def roofs():
    return [box("floor", ROOF, -8.3, TOP + 3.1, -14.35, 8.3, TOP + 3.35, 8.35), box("floor", ROOF, -14.6, TOP + 3.1, -8, -8.3, TOP + 3.35, 3.35),
            box("floor", ROOF, -8.3, 7.75, 8.1, 8.3, 7.95, 12.3), box("floor", ROOF, -14.6, 7.33, -10.85, -8.1, 7.58, -7.9),
            box("floor", ROOF, -3.2, 7.33, -24.6, 3.2, 7.58, -14.1)]


def propose(current):
    def drop(b):
        x0, y0, z0, x1, y1, z1 = b["b"]
        cx, cz, level = (x0 + x1) / 2, (z0 + z1) / 2, b["l"]
        if level == SUB or level == ROOF:
            return True
        if level == G and b["k"] == "floor" and x1 < -7.9 and y1 < 0.1:
            return True  # laje da torre: ganha o vao da escada do subsolo
        if level == U and x1 < -7.8 and (b["k"] == "ceil" or b["k"] in ("wall", "glass") and x1 < -14):
            return True
        if b["k"] not in ("wall", "glass"):
            return False
        if level == G:
            if 1.7 < cx < 2.15 and z1 < -9.9 and z0 > -15.95 and x1 - x0 < 0.6:
                return True
            if x0 > 2.9 and -14.3 < cz < -13.9 and y0 < 1:
                return True
            if cx < -8 and b["k"] == "wall" and 2.95 < cz < 3.15 and x1 - x0 > 5:
                return True
            if 7.6 < cx < 8.15 and (z0 > -14.1 and z1 < -9.9 or z0 > -2.1 and z1 < 4.05):
                return True
        if level == U:
            if 9.8 < cz < 10.2 or cx < -1.6 and -13.2 < cz < -12.8 and x1 - x0 > 5:
                return True
            if -1.72 < cx < -1.5 and z0 > 2.7 and z1 < 10.1:
                return True
            if 1.5 < cx < 1.72 and z1 < -2.7 and z0 > -14.1:
                return True
        return False

    kept = [b for b in (stack_third(b) if b["l"] == REC else b for b in current) if b and not drop(b)]
    new = []
    # Vazio nordeste do terreo: sanitarios + recuo externo coberto. A porta de
    # emergencia fica no lugar e passa a dar direto para fora (cap. 4 exige).
    new += walls(G, "z", 2, -15.9, -10, 0, doors=(-13.4, -11.1))
    new += walls(G, "x", -12.2, 2.1, 7.9, 0)
    new += walls(G, "z", 8, -12.2, -10, 0)
    new.append(box("wall", G, 7.75, 0, -14.15, 8.1, 2.7, -13.8))
    new.append(box("wall", G, 7.9, 2.7, -14.1, 8.1, 4, -12.2))
    new.append(box("floor", G, 2.1, -0.2, -14, 8, 0, -10))
    new.append(box("floor", G, 8, -0.2, -17, 13, 0, -10))
    new.append(box("ceil", G, 2, 3, -14, 8, 3.2, -10))
    # Torre de servico: saida para o patio, trancada com corrente.
    new += walls(G, "x", 3.1, -14.4, -7.92, 0, doors=(-8.95,))
    new.append(box("wall", G, -14.4, 3, 3, -7.92, 4, 3.2))
    new.append(box("floor", G, -14.4, -0.2, 3.2, -8.1, 0, 7))
    # Copa ganha janela para a rua.
    new += walls(G, "z", 8, -2, 4, 0, windows=((1, 1.8),))
    # Porta do subsolo sob o lance superior da escada de servico.
    new += [b for b in walls(G, "z", -9.3, -10.05, -7.95, 0, doors=(-9,))]
    # Frente do 2o andar: janelas alinhadas com as do terreo, fora das divisorias.
    new += walls(U, "x", 10, -8, 8, 4.2, windows=((-5.5, 2), (-3.25, 2), (3.25, 2), (5.5, 2)))
    new += walls(U, "z", -1.6, 2.75, 10, 4.2, doors=(8.5,))
    new += walls(U, "z", 1.6, -14, -2.75, 4.2, doors=(-10.2,))
    new += service_stairs() + third_floor() + basement() + roofs()
    for b in new:
        if b["l"] == SUB and b["k"] in ("floor", "prop") and b["b"][1] < DEEP + 0.1:
            continue  # piso e moveis das salas do subsolo: mesma sala, so mudou de lugar
        b["n"] = 1
    return kept + new


def room(level, name, x0, z0, x1, z1, bad=0):
    return {"l": level, "n": name, "r": [x0, z0, x1, z1], "bad": bad}


COMMON = [
    room(G, "Recepção", -8, 4, 8, 12), room(G, "Corredor", -2, -15.8, 2, 4), room(G, "Segurança", -8, -2, -2, 4),
    room(G, "Almoxarifado", -8, -6, -2, -2), room(G, "Sala técnica", -8, -14, -2, -6), room(G, "Copa", 2, -2, 8, 4),
    room(G, "Arquivo", 2, -10, 8, -2), room(G, "Escada principal", -3, -24.3, 3, -15.8), room(G, "Escada de serviço", -14.3, -10.5, -8, 3),
    room(U, "Corredor 2º", -1.6, -14, 1.6, 10), room(U, "TI", -8, -3, -1.6, 7), room(U, "Reuniões", 1.6, -9, 8, 5), room(U, "Pessoal", 1.6, 5, 8, 10),
    room(REC, "Corredor de pesquisa", -14.5, -40.7, -11.5, -18.7), room(REC, "Lance extra", -15, -18.7, -11, -9.8),
]
NOW = COMMON + [
    room(SUB, "Contenção", 1.56, -5.5, 29.56, -2.5), room(SUB, "Núcleo", 29.56, -9, 41.56, 1), room(SUB, "Escadaria do subsolo", -8.4, -6.6, 1.6, -1.4),
    room(G, "Vazio, sem porta", 2, -14, 8, -10, 1), room(U, "Vazio, sem porta", 1.6, -14, 8, -9, 1),
    room(U, "Vazio com 2 janelas", -8, 7, -1.6, 10, 1), room(U, "Vão das portas falsas", -8, -5, -1.6, -3, 1), room(U, "Administração", -8, -13, -1.6, -5),
]
NEXT = [r for r in COMMON if r["l"] != REC] + [
    room(G, "Sanitários", 2, -12.2, 8, -10, 2), room(G, "Recuo coberto (fora)", 2, -14, 8, -12.2, 2), room(G, "Estacionamento (fora)", 8, -17, 13, -10, 2), room(G, "Pátio (fora)", -14.4, 3.2, -8.1, 7, 2), room(U, "Sanitários / DML", 1.6, -14, 8, -9, 2),
    room(U, "Gerência", -8, 7, -1.6, 10, 2), room(U, "Depósito trancado", -8, -5, -1.6, -3, 2), room(U, "Administração", -8, -14, -1.6, -5),
    room(U, "Lance extra", -14.3, -7.8, -8, 3, 2),
    room(REC, "Corredor de pesquisa", -1.5, -14, 1.5, 8), room(REC, "Passagem", -8, -5, -1.5, -3.2, 2), room(REC, "RH", -8, -3.2, -1.5, 8), room(REC, "Arquivo Histórico", -8, -14, -1.5, -5),
    room(REC, "Observação", 1.5, -3, 8, 8), room(REC, "Equipamentos", 1.5, -14, 8, -3),
    room(SUB, "Escadaria do subsolo", -14.3, -10.5, -8, 3), room(SUB, "Controle de acesso", -8, -14, -1.5, -8, 2), room(SUB, "Contenção", -1.5, -14, 1.5, 4), room(SUB, "Laboratório", -3, -24.3, 3, -14),
    room(SUB, "Perfis", -8, -8, -1.5, -2), room(SUB, "Servidores", -8, -2, -1.5, 4), room(SUB, "Sala de controle", 1.5, -14, 8, -4), room(SUB, "Manutenção", 1.5, -4, 8, 4), room(SUB, "Núcleo", -8, 4, 8, 12),
]

# at = [x, y, z]; w = peso: 3 quebra a logica, 2 estranha, 1 detalhe
ISSUES = [
    dict(l=G, w=3, at=[5, 1, -12], t="Sala fechada sem porta no térreo",
         now="24 m² entre o arquivo e o fundo do prédio. Tem parede dos quatro lados e nenhuma entrada.",
         fix="Vira sanitários, que o prédio não tem, e um recuo externo coberto para a saída de emergência."),
    dict(l=G, w=3, at=[1.9, 1.5, -13.4], t="A saída de emergência não sai",
         now="A porta está numa parede interna e dá nessa sala fechada, a 6 m da parede de fora.",
         fix="A porta não sai do lugar nem do quadro da CAM-02, mas passa a dar direto para fora. O capítulo 4 depende disso: Daniel espera ver chuva no visor e vê luz fluorescente."),
    dict(l=G, w=3, at=[-8.2, 1.5, -4], at2=[-9.3, 1.5, -9], t="O subsolo não encaixa embaixo do térreo",
         now="A escadaria de 5 × 10 m ocuparia o almoxarifado e quase toda a largura do corredor principal. A mancha vermelha mostra onde.",
         fix="A porta vai para baixo da escada de serviço. Três lances descem dentro da própria torre, e o subsolo fica inteiro sob o prédio. São as mesmas salas, mais curtas, com o núcleo no fim."),
    dict(l=U, w=3, at=[-2.2, 6, 10], t="Janelas cortadas pela divisória do corredor",
         now="As duas janelas centrais da frente vão de 1,2 a 3,2 m do eixo, e a divisória está em 1,6 m. Um pedaço do vidro tem parede atrás.",
         fix="As quatro janelas andam para fora da divisória e ficam alinhadas com as do térreo."),
    dict(l=U, w=3, at=[-4.8, 5.5, 8.5], t="Sala com janelas, mas sem porta",
         now="19 m² na frente do 2º andar. Da rua se veem duas janelas de uma sala onde ninguém entra.",
         fix="Vira a gerência, com porta para o corredor em frente à sala de pessoal."),
    dict(l=U, w=2, at=[4.8, 5.5, -11.5], t="Outra sala fechada no 2º andar",
         now="32 m² ao lado da escada, sem porta nem janela.",
         fix="Sanitários e depósito de limpeza, em cima dos sanitários do térreo."),
    dict(l=G, w=2, at=[-2.8, 2.3, -17.3], t="Setas da escada apontam para o lado errado",
         now="“Térreo / Recepção →” aponta para o norte, e a recepção fica ao sul. “Patamar / 2º andar →” aponta para a parede do fundo.",
         fix="Inverter as duas setas."),
    dict(l=ROOF, w=2, at=[6, 7.6, -15.4], t="Telhado passa 2 m da parede do fundo",
         now="O telhado termina em −16,3 m e a parede do fundo está em −14 m. A cornija e a platibanda ficam no ar.",
         fix="Encurtar telhado, platibanda e cornijas até a parede."),
    dict(l=G, w=2, at=[8, 1.8, 1], t="Copa sem janela numa parede externa",
         now="A copa encosta na fachada leste e é cega; o arquivo morto, que não precisa, tem duas janelas.",
         fix="Uma janela de 1,8 m na copa."),
    dict(l=REC, w=3, at=[-13, 6.5, -24], at2=[-4.8, 9.6, -4.1], t="O 3º andar fica fora do prédio",
         now="Seguindo a escada de verdade, ele cai atrás do prédio e só 0,7 m acima do 2º andar.",
         fix="Fica exatamente em cima do 2º andar. A escada de serviço ganha uma volta a mais, fechada atrás da porta que aparece no capítulo 3. Por fora ele é cego e recuado, então da rua parece casa de máquinas."),
    dict(l=U, w=1, at=[-3.4, 5.5, -4], t="Vão de 2 m atrás das portas falsas",
         now="A porta que responde às batidas e a porta com janela dão no mesmo vão de 13 m².",
         fix="Assumir como depósito trancado na planta do tablet. A geometria não muda."),
    dict(l=G, w=1, at=[0, 3.5, 12.4], t="Duas datas na mesma fachada",
         now="A placa da porta diz 1968 e o painel do letreiro diz 1978.",
         fix="Usar 1968 nas duas. É a data que se repete nas outras placas."),
    dict(l=G, w=2, at=[-8.95, 1.5, 3.1], t="“Saída de serviço” sem saída",
         now="A segurança tem uma porta chamada saída de serviço, mas a torre da escada não tem porta para a rua.",
         fix="Uma porta para o pátio, trancada com corrente. Explica o nome, e Daniel continua preso no turno."),
    dict(l=G, w=1, at=[-2, 1.2, -10], t="Portas que abrem para dentro do corredor",
         now="Segurança, almoxarifado, sala técnica, administração e TI abrem a folha no corredor. No 2º andar ela toma quase metade da passagem.",
         fix="Todas abrem para dentro da sala. Só as saídas abrem para fora."),
    # only=1: so aparece na ideia. Salas criadas por ela que ainda precisam de moveis.
    dict(l=SUB, w=1, only=1, at=[-4.8, -5, -11], t="Mobiliar: controle de acesso do subsolo",
         now="Sala nova, sem cena da história. É onde os pesquisadores se identificavam antes de entrar no setor secreto. A placa do Projeto MÍMESIS, que o roteiro põe na entrada, fica aqui.",
         fix="Já temos: mesa, cadeira, PC antigo, impressora, telefone, banco, cabideiro, arquivo de aço, câmera e extintor. Falta baixar: cafeteira, garrafa térmica, copos e bebedouro para o cantinho do café."),
    dict(l=U, w=1, only=1, at=[-6.6, 5.5, 8.5], t="Mobiliar: gerência",
         now="Sala nova na frente do 2º andar, com duas janelas para a rua.",
         fix="Já temos tudo: mesa, cadeira, PC antigo, telefone, estante, livros, arquivo de aço, planta e luminária de mesa."),
    dict(l=G, w=1, only=1, at=[6.6, 1, -11.1], t="Mobiliar: sanitários do térreo e do 2º andar",
         now="Salas novas nos dois andares. A do 2º andar divide espaço com o depósito de limpeza.",
         fix="Já temos: vassoura, lixeira e caixas. Falta baixar: vaso, pia, espelho, divisória, papeleira, balde e carrinho de limpeza."),
    dict(l=REC, w=1, only=1, at=[6.4, 9.4, 6.6], t="Mobiliar: partes que cresceram no 3º andar",
         now="A Observação ganhou 3 m para o sul e os Equipamentos ganharam 4 m para o norte. Esses trechos estão vazios.",
         fix="Já temos: arquivo de aço, estante, mesa, caixas e câmeras de segurança. Os Equipamentos continuam sem outra saída e com a poeira do chão intacta, porque a cena depende disso."),
]


EAST = 1.571


def basement_now(x, z):
    """Ponto local do subsolo (centro em x=-160) no predio, com a porta atual."""
    return 9.56 - z, x - 4


def map_doors(data):
    """[x, y, z, giro, nivel]; o giro e o do jogo (door.gd: folha abre para +z local)."""
    out = [[-8.22, 0, -4, EAST, G]]
    for d in data["doors"]:
        (x, y, z), yaw = d["at"], d["yaw"]
        if d["id"] in ("research_portal", "basement_portal", "research_return", "basement_return"):
            continue
        if abs(x) < 20:
            out.append([x, y, z, yaw, G if y < 4 else U])
        elif x > 0 and -20 < z < 10:
            out.append([x - 173, y + 4.9, z - 26.73, yaw, REC])
        elif x < 0 and -25 < z < 10:
            px, pz = basement_now(x + 160, z)
            out.append([px, -6.3, pz, yaw - EAST, SUB])
    return [[round(v, 3) for v in d] for d in out]


def idea_doors(doors):
    flip = {(-2, 1), (-2, -4), (-2, -10), (-1.6, -9), (-1.6, 2)}
    kept = [[*d[:3], -d[3], d[4]] if (d[0], d[2]) in flip else d for d in doors if d[4] in (G, U) and d[0] != -8.22]
    third = [[round(d[0] + 13, 2), TOP, round(d[2] + 26.73, 2), d[3], REC] for d in doors if d[4] == REC]
    third = [[*d[:3], -d[3], REC] if d[0] == -1.5 else d for d in third if d[2] < 7.9] + [[-1.5, TOP, -4.1, -EAST, REC], [-8, TOP, -4.1, EAST, REC]]
    under = [[-8, DEEP, -9, EAST], [0, DEEP, -14, math.pi], [-1.5, DEEP, -5, -EAST], [-1.5, DEEP, 1, -EAST], [1.5, DEEP, -9, EAST],
             [1.5, DEEP, 0, EAST], [0, DEEP, 4, 0]]
    return kept + third + [[*d, SUB] for d in under] + [
        [2, 0, -13.4, EAST, G], [2, 0, -11.1, EAST, G], [-8.95, 0, 3.1, 0, G], [-9.3, 0, -9, EAST, G],
        [-1.6, 4.2, 8.5, -EAST, U], [1.6, 4.2, -10.2, EAST, U], [-8.8, 4.2, -7.8, 0, U]]


def leaf(door):
    """Caixa da folha aberta: dobradica em -0,75 local, folha para +z local."""
    x, y, z, yaw, _ = door
    c, s = math.cos(yaw), math.sin(yaw)
    hx, hz = x - 0.75 * c, z + 0.75 * s
    tx, tz = hx + 1.45 * s, hz + 1.45 * c
    return min(hx, tx), y, min(hz, tz), max(hx, tx), y + 2.4, max(hz, tz)


def leaf_clashes(items, doors):
    out = []
    for d in doors:
        a = leaf(d)
        for p in items:
            b = p["b"]
            if p["k"] == "prop" and p["l"] == d[4] and all(a[i] < b[i + 3] - 0.05 and b[i] < a[i + 3] - 0.05 for i in range(3)):
                out.append((d[:3], [round(v, 1) for v in b]))
    return out


def main():
    data = json.loads((ROOT / ".local/map-export.json").read_text(encoding="utf-8"))
    now = measured(data)
    nxt = propose(now)
    # Autoteste minimo: a medicao tem de conter o que a pagina afirma.
    count = lambda items, k, l: sum(b["k"] == k and b["l"] == l for b in items)
    assert count(now, "glass", U) >= 14 and count(now, "wall", G) > 40, "medicao incompleta"
    assert count(nxt, "glass", G) == count(now, "glass", G) + 1, "a ideia deveria somar so a janela da copa no terreo"
    outside = [b for b in nxt if b["l"] in (SUB, REC) and not (b["b"][0] > -14.6 and b["b"][3] < 8.2 and b["b"][2] > -24.5 and b["b"][5] < 12.2)]
    assert not outside, f"3o andar ou subsolo fora do predio: {outside[:3]}"
    doors = map_doors(data)
    next_doors = idea_doors(doors)
    routes_now, blocked = mapa_rotas.chapters(now, mapa_rotas.places_now(basement_now), mapa_rotas.APART)
    routes_next, blocked_next = mapa_rotas.chapters(nxt, mapa_rotas.places_next(TOP, DEEP), mapa_rotas.JOINED)
    assert not blocked_next, f"a ideia fecha a historia em: {blocked_next}"
    assert not any(leg["hop"] for c in routes_next for leg in c["legs"]), "a ideia ainda depende de salto entre andares"
    closed_now = mapa_rotas.closed_rooms(now, NOW, mapa_rotas.APART, 4.9)
    closed_next = mapa_rotas.closed_rooms(nxt, NEXT, mapa_rotas.JOINED, TOP)
    assert closed_next == ["Depósito trancado"], f"salas sem acesso na ideia: {closed_next}"
    # Ninguem pode furar a ordem: em cada etapa, a ideia abre o mesmo que o jogo atual.
    places = mapa_rotas.places_now(basement_now)
    under = lambda x, z: (SUB, (basement_now(x, z)[0], DEEP, basement_now(x, z)[1]))
    fresh = {f"{r['n']} ({r['l']})": (0, tuple(r["p"])) for r in NEXT if r["bad"] == 2 and "p" in r and "(fora)" not in r["n"]}
    _, plan, early, late, opens = mapa_trancas.check(now, nxt, data, routes_now, routes_next, mapa_rotas.grid, mapa_rotas.APART,
                                                     mapa_rotas.JOINED, TOP, DEEP, places["third"], under, fresh)
    assert not early, f"a ideia abre antes da hora (etapa, lugar): {early[:5]}"
    assert not late, f"a ideia tranca o que hoje abre (etapa, lugar): {late[:5]}"
    assert not mapa_trancas.forced(plan), mapa_trancas.forced(plan)
    print("ordem da historia: 47 etapas iguais ao jogo atual; salas novas abrem na etapa", opens)
    print("historia no atual, trechos sem passagem:", blocked or "nenhum")
    print("salas fechadas no atual:", closed_now)
    for name, items, leaves in (("atual", now, doors), ("ideia", nxt, next_doors)):
        print(f"portas que batem em movel ({name}):", leaf_clashes(items, leaves) or "nenhuma")
    objects = mapa_objetos.collect(data)
    mapa_rotas.closed_rooms(now, [r for r in objects["rooms"] if r["l"] in mapa_rotas.APART], mapa_rotas.APART, 4.9)
    print(f"objetos: {len(objects['objects'])} em {len({o['t'] for o in objects['objects']})} tipos")
    payload = {"obj": objects, "now": now, "next": nxt, "roomsNow": NOW, "roomsNext": NEXT, "doorsNow": doors, "doorsNext": next_doors,
               "issues": ISSUES, "routesNow": routes_now, "routesNext": routes_next}
    page = (ROOT / "tools/mapa_modelo.html").read_text(encoding="utf-8")
    assert "/*DADOS*/null" in page
    out = ROOT / "docs/mapa/mapa.html"
    out.parent.mkdir(exist_ok=True)
    out.write_text(page.replace("/*DADOS*/null", json.dumps(payload, ensure_ascii=False, separators=(",", ":"))), encoding="utf-8")
    print(f"{out}: {len(now)} caixas medidas, {len(nxt)} na ideia")


if __name__ == "__main__":
    main()
