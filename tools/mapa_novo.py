"""Leva cada objeto medido para o lugar dele no mapa novo (a ideia de mapa_sketch.propose).

Terreo e 2o andar sao iguais. O 3o andar anda em bloco. No subsolo cada sala gira
ate a porta nova e as distancias encolhem para caber: ali a posicao e aproximada.
Grava em o["x"]: ausente = mesmo lugar; 0 = nao existe no mapa novo; ou
[giro em graus, dx, dy, dz, andar, sala], com p' = giro(p) + d.
"""
import mapa_objetos as mo
import mapa_sketch as sk

G, U, SUB, REC = sk.G, sk.U, sk.SUB, sk.REC
DY = sk.TOP - 4.9
TURN = {"Laboratório": 0, "Perfis": 90, "Servidores": 90, "Sala de controle": 90, "Manutenção": 90, "Contenção": -90, "Núcleo": -90}
# (pedaco do nome do objeto do corredor, sala da porta, porta hoje, porta no mapa novo)
SUB_DOORS = [("laboratório", "Laboratório", (5.56, -5.5), (0, -14)), ("perfis", "Perfis", (14.06, -5.5), (-1.5, -5)),
             ("servidores", "Servidores", (24.06, -5.5), (-1.5, 1)), ("controle", "Sala de controle", (6.56, -2.5), (1.5, -9)),
             ("manutenção", "Manutenção", (24.56, -2.5), (1.5, 0)), ("teclado da porta", "Manutenção", (24.56, -2.5), (1.5, 0)),
             ("núcleo", "Núcleo", (29.56, -4), (0, 4))]
# Portas do mapa novo que ainda nao existem como objeto no jogo.
FREE_DOORS = [(-1.5, sk.TOP, -4.1), (-8, sk.TOP, -4.1), (-8, sk.DEEP, -9)]


def spin(yaw, x, z):
    c, s = {0: (1, 0), 90: (0, 1), -90: (0, -1)}[yaw]
    return c * x + s * z, c * z - s * x


def about(yaw, old, new):
    x, z = spin(yaw, *old)
    return new[0] - x, new[1] - z


def fit(value, low, high, low2, high2, half):
    """Encosta na parede o que estava encostado e encolhe o resto."""
    a, b, c, d = low + half, high - half, low2 + half, high2 - half
    if b <= a or d <= c:
        return (low2 + high2) / 2
    return c + (min(max(value, a), b) - a) / (b - a) * (d - c)


def squeeze(o, old, new, yaw):
    b = o["b"]
    x, z = spin(yaw, (b[0] + b[3]) / 2, (b[2] + b[5]) / 2)
    p, q = spin(yaw, old[0], old[1]), spin(yaw, old[2], old[3])
    w, d = b[3] - b[0], b[5] - b[2]
    if yaw:
        w, d = d, w
    return (fit(x, *sorted((p[0], q[0])), new[0], new[2], w / 2) - x,
            fit(z, *sorted((p[1], q[1])), new[1], new[3], d / 2) - z)


def under(objects, o):
    """Movel de piso embaixo do objeto: quem esta em cima anda junto."""
    x, z = (o["b"][0] + o["b"][3]) / 2, (o["b"][2] + o["b"][5]) / 2
    return next((m for m in objects if m is not o and m["l"] == o["l"] and m["y"] < 0.1 and m["b"][4] - m["b"][1] > 0.4 and o["y"] >= 0.1
                 and m["b"][0] <= x <= m["b"][3] and m["b"][2] <= z <= m["b"][5] and not m["n"].startswith("Porta")), None)


def back_of_rh(o):
    """O fundo do RH vira passagem: mesmo passo de stack_third para os moveis."""
    x, z = (o["b"][0] + o["b"][3]) / 2 + 13, o["b"][2] + 26.73
    if o["r"] != "RH" or not -5 < z < -2:
        return 0
    if o["y"] > 0.1:
        return 1.8 if z < -3.1 else 0
    return 1.7 if x < -5 and z < -3 else 1.75 if z < -4 else 1.6 if z < -3 else 0 if x < -5 else 3.6


def spot(objects, o, rooms_now, rooms_next):
    kind, name = mo.ORDER[o["t"]], o["n"].lower()
    if o["l"] == mo.APART or o["r"] == "Escadaria do subsolo" and o["l"] == SUB or o["r"] == "Lance extra":
        return 0
    if name.startswith("subsolo — acesso") or name == "porta: subsolo":
        return [0, -1.08, 0, -5, G, "Escada de serviço"]
    if name == "porta: pesquisa — sem registro":
        return [0, 4.2, 2.1, 2.06, U, "Lance extra"]
    if o["l"] == REC:
        if mo.TYPES[kind][0] == "Construção" and kind != "Porta":
            return 0  # rodape das paredes antigas
        return [0, 13, DY, round(26.73 + back_of_rh(under(objects, o) or o), 3), REC, o["r"]]
    if o["l"] != SUB:
        return None
    if mo.TYPES[kind][0] == "Construção" and kind != "Porta":
        return 0
    if name.startswith("porta:") or o["r"] == "Contenção":
        for word, room, old, new in SUB_DOORS:
            if word in name:
                dx, dz = about(TURN[room], old, new)
                return [TURN[room], round(dx, 3), 0, round(dz, 3), SUB, o["r"]]
    yaw = TURN[o["r"]]
    dx, dz = squeeze(under(objects, o) or o, rooms_now[o["r"]], rooms_next[o["r"]], yaw)
    return [yaw, round(dx, 3), 0, round(dz, 3), SUB, o["r"]]


def place(collected, rooms_next):
    now = {r["n"]: r["r"] for r in collected["rooms"] if r["l"] == SUB}
    new = {r["n"]: r["r"] for r in rooms_next if r["l"] == SUB}
    objects = collected["objects"]
    for o in objects:
        x = spot(objects, o, now, new)
        if x is not None:
            o["x"] = x
    for o in objects:  # nada do 3o andar ou do subsolo pode cair fora do predio
        if o.get("x") and o["l"] in (SUB, REC):
            yaw, dx, _, dz = o["x"][:4]
            a, b = spin(yaw, o["b"][0], o["b"][2]), spin(yaw, o["b"][3], o["b"][5])
            assert all(-8.3 < v + dx < 8.3 for v in (a[0], b[0])) and all(-24.5 < v + dz < 12.3 for v in (a[1], b[1])), f"{o['n']} ({o['r']}) caiu fora do mapa novo"
    return sum(o.get("x") == 0 for o in objects)
