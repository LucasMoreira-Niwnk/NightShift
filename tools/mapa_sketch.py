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
import mapa_revisao
import mapa_rotas
import mapa_trancas

ROOT = pathlib.Path(__file__).resolve().parent.parent
FURNITURE = ("desk", "shelf_worn", "chair", "cabinet", "bench", "plant", "printer", "cardboard", "crt")
# Niveis: 0 terreo, 1 segundo andar, 2 subsolo, 3 terceiro andar (sem registro), 4 telhado
G, U, SUB, REC, ROOF = range(5)
TOP, DEEP = 8.4, -6.3  # pisos do 3o andar (o do jogo) e do subsolo na ideia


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
        if kind is None or "ParedeLisa" in path or "Abandono_" in path:  # tampa o vao da porta do 3o andar ate o capitulo 3; peca do abandono e movel
            continue
        if "Subsolo/" in path and cz < 40:
            # A porta fica na parede do almoxarifado, virada para leste:
            # "em frente" no subsolo (-z) e leste (+x) no predio.
            x0, x1, z0, z1 = b[0] + 160, b[3] + 160, b[2], b[5]
            if kind == "floor" and b[1] > 2.5 and b[4] > 2.9 and abs(b[1] - 6.1) > 0.3:
                continue
            add(kind, SUB, (9.56 - z1, b[1] - 6.3, x0 - 4, 9.56 - z0, b[4] - 6.3, x1 - 4))
        elif "PesquisaComportamental/" in path:
            if mesh["maker"] != "interactable":
                add("ceil" if kind == "floor" and b[1] > TOP + 2 else kind, REC, b)
        elif abs(cx) < 15 and -25 < cz < 12.3:
            if any(t in path for t in ("Facade", "Neglect", "RefInteracao", "FechamentoPesquisa")):
                continue
            if kind == "floor":
                top = b[4]
                if abs(b[1] - 3) < 0.02 or 7.15 < b[1] < 7.3 or abs(b[1] - TOP - 3) < 0.02:
                    add("ceil", G if b[1] < 4 else U if b[1] < TOP else REC, b)  # forro: so aparece andando por dentro
                    if 7.2 < b[1] < 7.3:
                        add("floor", ROOF, b)  # torres das escadas: a laje tambem e telhado
                    continue
                if path.startswith("Stairwells") and abs(top - TOP) < 0.05:
                    add("floor", REC, b)  # chegada do lance extra
                    continue
                if top > 7.2:
                    if top > TOP + 3:
                        add("floor", ROOF, b)
                    elif b[3] - b[0] > 15:  # telhado antigo: so a frente ficou de fora do 3o andar
                        add("floor", ROOF, (b[0], b[1], 8.1, b[3], b[4], b[5]))
                    continue
                if 0.5 < top < 2 or 2.2 < top < 4.15 or top < -0.05 or b[3] - b[0] > 30:
                    continue
                add("floor", U if top > 4 else G, b)
            elif kind == "step":
                add("step", G if b[4] <= 2.12 else U if b[4] <= 6.32 else REC, b)
            elif b[1] < 7.2 or b[4] > TOP + 3 or path.startswith("Stairwells"):  # o resto e platibanda
                if b[1] < 3.0:
                    add(kind, G, (b[0], b[1], b[2], b[3], min(b[4], 4.0), b[5]))
                if b[4] > 4.9:
                    add(kind, U, (b[0], max(b[1], 4.2), b[2], b[3], min(b[4], 7.2 if b[4] < 8 else TOP), b[5]))
                if b[4] > TOP + 0.5:
                    add(kind, REC, (b[0], max(b[1], TOP), b[2], b[3], b[4], b[5]))
    # Faixa fechada entre o forro do terreo e a laje (docs/BUILDING_LAYOUT.md).
    for b in ((-8.1, 3, -14, -7.9, 3.9, 12), (7.9, 3, -14, 8.1, 3.9, 12), (-8, 3, 11.9, 8, 3.9, 12.1)):
        add("wall", G, b)
    for model in data["models"]:
        m, s = model["min"], model["size"]
        if abs(m[0]) < 15 and -25 < m[2] < 12 and any(t in model["asset"].lower() for t in FURNITURE):
            add("prop", REC if m[1] > 8 else U if m[1] > 4 else G, (*m, *(m[i] + s[i] for i in range(3))))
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


def service_stairs():
    """Torre: a escada de servico desce mais tres lances, ate o subsolo."""
    new = []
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


def propose(current):
    """Do terreo ao 3o andar o jogo ja esta corrigido: aqui so entram o subsolo e a descida ate ele."""
    def drop(b):
        x0, y0, z0, x1, y1, z1 = b["b"]
        cx, cz, level = (x0 + x1) / 2, (z0 + z1) / 2, b["l"]
        if level == SUB:
            return True
        if level == G and b["k"] == "floor" and x1 < -7.9 and y1 < 0.1:
            return True  # laje da torre: ganha o vao da escada do subsolo
        if b["k"] not in ("wall", "glass"):
            return False
        return level == U and cx < -1.6 and -13.2 < cz < -12.8 and x1 - x0 > 5

    kept = [b for b in current if not drop(b)]
    new = []
    # Porta do subsolo sob o lance superior da escada de servico.
    new += [b for b in walls(G, "z", -9.3, -10.05, -7.95, 0, doors=(-9,))]
    new += service_stairs() + basement()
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
    room(U, "Lance extra", -14.3, -7.8, -8, 3),
    room(REC, "Corredor de pesquisa", -1.5, -14, 1.5, 8), room(REC, "Passagem", -8, -5, -1.5, -3.2), room(REC, "RH", -8, -3.2, -1.5, 8), room(REC, "Arquivo Histórico", -8, -14, -1.5, -5),
    room(REC, "Observação", 1.5, -3, 8, 8), room(REC, "Equipamentos", 1.5, -14, 8, -3),
]
NOW = COMMON + [
    room(SUB, "Contenção", 1.56, -5.5, 29.56, -2.5), room(SUB, "Núcleo", 29.56, -9, 41.56, 1), room(SUB, "Escadaria do subsolo", -8.4, -6.6, 1.6, -1.4),
    room(G, "Vazio, sem porta", 2, -14, 8, -10, 1), room(U, "Vazio, sem porta", 1.6, -14, 8, -9, 1),
    room(U, "Vazio com 2 janelas", -8, 7, -1.6, 10, 1), room(U, "Vão das portas falsas", -8, -5, -1.6, -3, 1), room(U, "Administração", -8, -13, -1.6, -5),
]
NEXT = COMMON + [
    room(G, "Sanitários", 2, -12.2, 8, -10, 2), room(G, "Recuo coberto (fora)", 2, -14, 8, -12.2, 2), room(G, "Estacionamento (fora)", 8, -17, 13, -10), room(G, "Pátio (fora)", -14.4, 3.2, -8.1, 7), room(U, "Sanitários / DML", 1.6, -14, 8, -9, 2),
    room(U, "Gerência", -8, 7, -1.6, 10, 2), room(U, "Depósito trancado", -8, -5, -1.6, -3, 2), room(U, "Administração", -8, -14, -1.6, -5),
    room(SUB, "Escadaria do subsolo", -14.3, -10.5, -8, 3), room(SUB, "Controle de acesso", -8, -14, -1.5, -8, 2), room(SUB, "Contenção", -1.5, -14, 1.5, 4), room(SUB, "Laboratório", -3, -24.3, 3, -14),
    room(SUB, "Perfis", -8, -8, -1.5, -2), room(SUB, "Servidores", -8, -2, -1.5, 4), room(SUB, "Sala de controle", 1.5, -14, 8, -4), room(SUB, "Manutenção", 1.5, -4, 8, 4), room(SUB, "Núcleo", -8, 4, 8, 12),
]


def rooms_now(data):
    """Salas do jogo medido. Sala que ganhou porta usa o nome novo, o mesmo da ideia."""
    opened = {d["id"] for d in data["doors"]}
    renamed = {"restrooms": ((G, "Vazio, sem porta"), ("Sanitários", "Recuo coberto (fora)")), "management": ((U, "Vazio com 2 janelas"), ("Gerência",)),
               "restrooms_upper": ((U, "Vazio, sem porta"), ("Sanitários / DML",))}
    done = {old: new for door, (old, new) in renamed.items() if door in opened}
    out = [r for r in NOW if (r["l"], r["n"]) not in done]
    return out + [dict(r, bad=0) for (level, _), names in done.items() for r in NEXT if r["l"] == level and r["n"] in names]


# at = [x, y, z]; w = peso: 3 quebra a logica, 2 estranha, 1 detalhe; ok = ja corrigido no jogo
ISSUES = [
    dict(l=G, w=3, at=[5, 1, -12], t="Sala fechada sem porta no térreo",
         now="24 m² entre o arquivo e o fundo do prédio. Tem parede dos quatro lados e nenhuma entrada.",
         ok="Virou sanitários, trancados até o projeto ter vaso e pia, e um recuo coberto atrás da saída de emergência."),
    dict(l=G, w=3, at=[1.9, 1.5, -13.4], t="A saída de emergência não sai",
         now="A porta está numa parede interna e dá nessa sala fechada, a 6 m da parede de fora.",
         ok="A porta continua no mesmo lugar e no quadro da CAM-02, e agora dá num recuo coberto, aberto para os fundos."),
    dict(l=G, w=3, at=[-8.2, 1.5, -4], at2=[-9.3, 1.5, -9], mark=1, t="O subsolo não encaixa embaixo do térreo",
         now="A escadaria de 5 × 10 m ocuparia o almoxarifado e quase toda a largura do corredor principal. A mancha vermelha mostra onde.",
         fix="A porta vai para baixo da escada de serviço. Três lances descem dentro da própria torre, e o subsolo fica inteiro sob o prédio. São as mesmas salas, mais curtas, com o núcleo no fim."),
    dict(l=U, w=3, at=[-2.2, 6, 10], t="Janelas cortadas pela divisória do corredor",
         now="As duas janelas centrais da frente vão de 1,2 a 3,2 m do eixo, e a divisória está em 1,6 m. Um pedaço do vidro tem parede atrás.",
         ok="As quatro janelas saíram de cima da divisória."),
    dict(l=U, w=3, at=[-4.8, 5.5, 8.5], t="Sala com janelas, mas sem porta",
         now="19 m² na frente do 2º andar. Da rua se veem duas janelas de uma sala onde ninguém entra.",
         ok="Virou a gerência, com porta para o corredor, luz e móveis."),
    dict(l=U, w=2, at=[4.8, 5.5, -11.5], t="Outra sala fechada no 2º andar",
         now="32 m² ao lado da escada, sem porta nem janela.",
         ok="Virou sanitários e depósito de limpeza, trancados até o projeto ter vaso e pia."),
    dict(l=G, w=2, at=[-2.8, 2.3, -17.3], t="Setas da escada apontam para o lado errado",
         now="“Térreo / Recepção →” aponta para o norte, e a recepção fica ao sul. “Patamar / 2º andar →” aponta para a parede do fundo.",
         ok="As setas foram invertidas, e as placas ficaram legíveis."),
    dict(l=ROOF, w=2, at=[6, 7.6, -15.4], t="Telhado passa 2 m da parede do fundo",
         now="O telhado termina em −16,3 m e a parede do fundo está em −14 m. A cornija e a platibanda ficam no ar.",
         ok="Telhado, platibanda e cornijas terminam na parede."),
    dict(l=G, w=2, at=[8, 1.8, 1], t="Copa sem janela numa parede externa",
         now="A copa encosta na fachada leste e é cega; o arquivo morto, que não precisa, tem duas janelas.",
         ok="A copa ganhou uma janela de 1,8 m."),
    dict(l=REC, w=3, at=[-4.8, 9.6, -4.1], t="O 3º andar ficava fora do prédio",
         now="Seguindo a escada de verdade, ele caía atrás do prédio e só 0,7 m acima do 2º andar.",
         ok="Fica exatamente em cima do 2º andar. A escada de serviço ganhou uma volta a mais, fechada atrás da porta que aparece no capítulo 3. Por fora ele é cego e recuado, então da rua parece casa de máquinas."),
    dict(l=U, w=1, at=[-3.4, 5.5, -4], t="Vão de 2 m atrás das portas falsas",
         now="A porta que responde às batidas e a porta com janela dão no mesmo vão de 13 m².",
         ok="Aparece como depósito trancado na planta do tablet."),
    dict(l=G, w=1, at=[0, 3.5, 12.4], t="Duas datas na mesma fachada",
         now="A placa da porta diz 1968 e o painel do letreiro diz 1978.",
         ok="1968 nas duas placas."),
    dict(l=G, w=2, at=[-8.95, 1.5, 3.1], t="“Saída de serviço” sem saída",
         now="A segurança tem uma porta chamada saída de serviço, mas a torre da escada não tem porta para a rua.",
         ok="Tem uma porta para o pátio, trancada com corrente."),
    dict(l=G, w=1, at=[-2, 1.2, -10], t="Portas que abrem para dentro do corredor",
         now="Segurança, almoxarifado, sala técnica, administração e TI abrem a folha no corredor. No 2º andar ela toma quase metade da passagem.",
         ok="As cinco abrem para dentro da sala. Na revisão, mais cinco no subsolo e no 3º andar."),
    # only=1: so aparece na ideia. Salas criadas por ela que ainda precisam de moveis.
    dict(l=SUB, w=1, only=1, at=[-4.8, -5, -11], t="Mobiliar: controle de acesso do subsolo",
         now="Sala nova, sem cena da história. É onde os pesquisadores se identificavam antes de entrar no setor secreto. A placa do Projeto MÍMESIS, que o roteiro põe na entrada, fica aqui.",
         fix="Já temos: mesa, cadeira, PC antigo, impressora, telefone, banco, cabideiro, arquivo de aço, câmera e extintor. Falta baixar: cafeteira, garrafa térmica, copos e bebedouro para o cantinho do café."),
    dict(l=G, w=1, at=[6.6, 1, -11.1], t="Sanitários vazios",
         now="Os sanitários do térreo e do 2º andar eram salas sem nada dentro.",
         ok="Ganharam vasos, pias, espelho, cabines, lixeira e material de limpeza, feitos no próprio jogo, sem baixar modelo."),
    dict(l=G, w=1, at=[0, 1.2, 2.5], t="Prédio limpo demais para dois anos fechado",
         now="As salas estavam limpas e quase sem móveis, apesar de o prédio estar fechado há mais de dois anos.",
         ok="Todas as salas ganharam mofo, reboco caído, poeira, luz queimada, papéis no chão e móveis largados. Na aba Objetos dá para mostrar só o que entrou. O subsolo continua limpo de propósito: lá a máquina nunca parou."),
    dict(l=REC, w=1, at=[6.4, 9.4, 6.6], t="Pontas vazias no 3º andar",
         now="A Observação e os Equipamentos cresceram até as paredes do prédio, e as pontas ficaram sem nada.",
         ok="Ganharam estantes, caixas e luz. A poeira do chão dos Equipamentos continua intacta, porque a cena depende dela."),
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
        if d["id"] in ("basement_portal", "basement_return"):
            continue
        if abs(x) < 20:
            out.append([x, y, z, yaw, G if y < 4 else U if y < 8 else REC])
        elif x < 0 and -25 < z < 10:
            px, pz = basement_now(x + 160, z)
            out.append([px, -6.3, pz, yaw - EAST, SUB])
    return [[round(v, 3) for v in d] for d in out]


def idea_doors(doors):
    kept = [d for d in doors if d[4] != SUB and d[0] != -8.22]
    under = [[-8, DEEP, -9, EAST], [0, DEEP, -14, math.pi], [-1.5, DEEP, -5, -EAST], [-1.5, DEEP, 1, -EAST], [1.5, DEEP, -9, EAST],
             [1.5, DEEP, 0, EAST], [0, DEEP, 4, 0]]
    return kept + [[*d, SUB] for d in under] + [[-9.3, 0, -9, EAST, G]]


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
    import mapa_novo  # usa as constantes daqui: so depois de tudo carregado
    data = json.loads((ROOT / ".local/map-export.json").read_text(encoding="utf-8"))
    now = measured(data)
    nxt = propose(now)
    # Autoteste minimo: a medicao tem de conter o que a pagina afirma.
    count = lambda items, k, l: sum(b["k"] == k and b["l"] == l for b in items)
    assert count(now, "glass", U) >= 14 and count(now, "wall", G) > 40, "medicao incompleta"
    assert count(nxt, "glass", G) == count(now, "glass", G), "a ideia nao mexe nas janelas do terreo"
    outside = [b for b in nxt if b["l"] in (SUB, REC) and not (b["b"][0] > -14.6 and b["b"][3] < 8.35 and b["b"][2] > -24.5 and b["b"][5] < 12.2)]
    assert not outside, f"3o andar ou subsolo fora do predio: {outside[:3]}"
    doors = map_doors(data)
    next_doors = idea_doors(doors)
    routes_now, blocked = mapa_rotas.chapters(now, mapa_rotas.places_now(basement_now, TOP), mapa_rotas.APART)
    routes_next, blocked_next = mapa_rotas.chapters(nxt, mapa_rotas.places_next(TOP, DEEP), mapa_rotas.JOINED)
    assert not blocked_next, f"a ideia fecha a historia em: {blocked_next}"
    assert not any(leg["hop"] for c in routes_next for leg in c["legs"]), "a ideia ainda depende de salto entre andares"
    rooms = rooms_now(data)
    closed_now = mapa_rotas.closed_rooms(now, rooms, mapa_rotas.APART, TOP)
    closed_next = mapa_rotas.closed_rooms(nxt, NEXT, mapa_rotas.JOINED, TOP)
    assert closed_next == ["Recuo coberto (fora)", "Depósito trancado"], f"salas sem acesso na ideia: {closed_next}"  # o recuo e da rua: a porta de emergencia so se inspeciona
    # Ninguem pode furar a ordem: em cada etapa, a ideia abre o mesmo que o jogo atual.
    places = mapa_rotas.places_now(basement_now, TOP)
    under = lambda x, z: (SUB, (basement_now(x, z)[0], DEEP, basement_now(x, z)[1]))
    fresh = {f"{r['n']} ({r['l']})": (0, tuple(r["p"])) for r in NEXT if r["bad"] == 2 and "p" in r and "(fora)" not in r["n"]}
    today, plan, early, late, opens = mapa_trancas.check(now, nxt, data, routes_now, routes_next, mapa_rotas.grid, mapa_rotas.APART,
                                                     mapa_rotas.JOINED, DEEP, places["gate"], under, fresh)
    assert not early, f"a ideia abre antes da hora (etapa, lugar): {early[:5]}"
    assert not late, f"a ideia tranca o que hoje abre (etapa, lugar): {late[:5]}"
    for which in (today, plan):  # o 3o andar ja e a pe no jogo: as mesmas regras valem hoje
        assert not mapa_trancas.forced(which), mapa_trancas.forced(which)
    print("ordem da historia: 47 etapas iguais ao jogo atual; salas novas abrem na etapa", opens)
    print("historia no atual, trechos sem passagem:", blocked or "nenhum")
    print("salas fechadas no atual:", closed_now)
    for name, items, leaves in (("atual", now, doors), ("ideia", nxt, next_doors)):
        print(f"portas que batem em movel ({name}):", leaf_clashes(items, leaves) or "nenhuma")
    objects = mapa_objetos.collect(data)
    mapa_rotas.closed_rooms(now, [r for r in objects["rooms"] if r["l"] in mapa_rotas.APART], mapa_rotas.APART, TOP)
    print(f"objetos: {len(objects['objects'])} em {len({o['t'] for o in objects['objects']})} tipos")
    found = mapa_revisao.review(data, objects)
    fresh_found = [f["id"] for f in found if not f["st"]]
    assert not fresh_found, f"achado novo na revisao: corrigir (FEITO) ou deixar esperando (WAITING): {fresh_found}"
    fixed = mapa_revisao.done(objects)
    print(f"revisao: {len(fixed)} corrigidos, {len(found)} esperando resposta")
    print(f"mapa novo: {mapa_novo.place(objects, NEXT)} pecas sem lugar (cenas a parte, escadas e rodapes trocados)")
    free = [d for d in next_doors if any(math.dist(d[:3], f) < 0.3 for f in mapa_novo.FREE_DOORS)]
    assert len(free) == len(mapa_novo.FREE_DOORS), "porta nova sumiu da ideia"
    payload = {"doorsFree": free, "obj": objects, "review": {"kinds": mapa_revisao.KINDS, "found": fixed + found}, "now": now, "next": nxt, "roomsNow": rooms, "roomsNext": [dict(r, bad=0) if any((r["l"], r["n"]) == (q["l"], q["n"]) for q in rooms) else r for r in NEXT], "doorsNow": doors, "doorsNext": next_doors,
               "issues": sorted(ISSUES, key=lambda q: "ok" in q), "routesNow": routes_now, "routesNext": routes_next}
    page = (ROOT / "tools/mapa_modelo.html").read_text(encoding="utf-8")
    assert "/*DADOS*/null" in page
    out = ROOT / "docs/mapa/mapa.html"
    out.parent.mkdir(exist_ok=True)
    out.write_text(page.replace("/*DADOS*/null", json.dumps(payload, ensure_ascii=False, separators=(",", ":"))), encoding="utf-8")
    print(f"{out}: {len(now)} caixas medidas, {len(nxt)} na ideia")


if __name__ == "__main__":
    main()
