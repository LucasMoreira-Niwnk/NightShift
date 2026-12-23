"""Da para furar a ordem da historia? Testa a planta com as portas trancadas de cada etapa.

LOCKS copia as regras de chapter.gd e late_chapters.gd (can_open, portal, gate_override).
Comparacao: em cada etapa, a ideia so pode alcancar as paradas que o jogo atual alcanca.
O teste e pessimista: a rua conta como livre em volta do predio inteiro e, na ideia, o
jogador pode cair de qualquer beirada (guarda-corpos nao entram na planta).
ponytail: as regras foram copiadas a mao; se can_open mudar, mude LOCKS.
"""
from mapa_rotas import CELL, RADIUS, STEP, around, near

ALWAYS = (-2, 99)
# porta: etapas [de, ate) em que nao passa. -1 = antes do cracha.
LOCKS = {
    "security": [(-1, 0)], "technical": [(-1, 4)], "stairs": [(-1, 4), (9, 10), (15, 16)], "upper_gate": [(-1, 4), (9, 10), (15, 16)],
    "meeting": [(-1, 14)], "service_upper": [(-1, 15)], "service_exit": [(-1, 16)],
    # 25: a porta leva ao corredor repetido. 33: trancada por dentro. 34: so abre por dentro.
    "research_portal": [(-1, 20), (25, 26), (34, 35)], "research_gate": [(-1, 20), (25, 26), (33, 34)],
    "observation": [(-1, 22), (34, 35)], "equipment": [(-1, 22), (34, 35)], "rh": [(34, 35)], "hist_archive": [(34, 35)],
    "basement_portal": [(-1, 35)], "servers": [(-1, 40)], "core": [(-1, 41)], "maintenance": [(-1, 41)],
    "emergency": [ALWAYS], "patio": [ALWAYS],
}
# Portas de transicao do jogo atual: (porta, lado do predio, grupo, chegada).
PORTALS = (("research_portal", "landing", "gate"), ("basement_portal", "door", "hall"))


def columns(boxes, group, groups):
    """Tudo que um corpo atravessaria ao cair, por coluna."""
    out = {}
    for b in boxes:
        if groups[b["l"]] != group or b["k"] in ("prop", "ceil"):
            continue
        x0, y0, z0, x1, y1, z1 = b["b"]
        grow = RADIUS if b["k"] in ("wall", "glass") else 0.1
        for i in range(int((x0 - grow) // CELL) + 1, int((x1 + grow) // CELL) + 1):
            for j in range(int((z0 - grow) // CELL) + 1, int((z1 + grow) // CELL) + 1):
                out.setdefault((i, j), []).append((y0, y1))
    return out


def falls(cells, solid, node):
    i, j, y = node
    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        at = i + di, j + dj
        below = [t for t in cells.get(at, ()) if t < y - STEP]
        if below and not any(a < y + 1.7 and b > max(below) + 0.5 for a, b in solid.get(at, ())):
            yield *at, max(below)


def spread(cells, solid, seeds, shut):
    seen, todo = set(), [s for s in seeds if s and s not in shut]
    while todo:
        node = todo.pop()
        if node in seen:
            continue
        seen.add(node)
        todo += [n for n in (*around(cells, node), *(falls(cells, solid, node) if solid else ())) if n not in shut and n not in seen]
    return seen


def plug(cells, door):
    """Celulas do vao: 1,5 m de largura, 2,5 m de altura."""
    x, y, z, across = door
    hx, hz = (0.1, 0.75) if across else (0.75, 0.1)
    return {(i, j, t) for (i, j), tops in cells.items() for t in tops
            if abs(i * CELL - x) <= hx + RADIUS and abs(j * CELL - z) <= hz + RADIUS and abs(t - y) < 0.6}


def shut_at(stage):
    return {d for d, spans in LOCKS.items() if any(a <= stage < b for a, b in spans)}


class Plan:
    def __init__(self, grids, doors, stops, streets, portals=(), solids=None):
        """grids {grupo: celulas}; doors {nome: (grupo, porta)}; stops {nome: (grupo, ponto)}."""
        self.grids, self.portals, self.solids = grids, portals, solids or {}
        self.plugs = {name: (g, plug(grids[g], d)) for name, (g, d) in doors.items()}
        lost = [n for n, (_, c) in self.plugs.items() if not c and n != "emergency"]  # hoje a de emergencia e so parede
        assert not lost, f"porta sem vao: {lost}"
        self.stops = {name: (g, near(grids[g], p)) for name, (g, p) in stops.items()}
        self.streets = [(0, near(grids[0], p)) for p in streets]
        assert all(n for _, n in self.streets), "rua sem piso"

    def reach(self, seeds, shut):
        """Paradas alcancadas a partir de pontos [(grupo, celula)], com as portas 'shut' fechadas."""
        seen = {g: set() for g in self.grids}
        todo = list(seeds)
        while todo:
            for g in self.grids:
                closed = set().union(*(c for n, (h, c) in self.plugs.items() if n in shut and h == g))
                seen[g] |= spread(self.grids[g], self.solids.get(g), [n for h, n in todo if h == g], closed)
            todo = []
            for door, here, there in self.portals:
                a, b = self.stops[here], self.stops[there]
                inside = a[1] in seen[a[0]], b[1] in seen[b[0]]
                if door not in shut and inside[0] != inside[1]:
                    todo.append(b if inside[0] else a)
        return {n for n, (g, c) in self.stops.items() if c in seen[g]}, seen


def report(now, idea, extra):
    """Etapas em que a ideia abre algo que o jogo atual mantem fechado (e o contrario)."""
    early, late, opens, done = [], [], {}, {}
    for stage in range(-1, 46):
        shut = frozenset(shut_at(stage))
        if shut not in done:  # etapas com as mesmas trancas dao o mesmo resultado
            done[shut] = now.reach(now.streets, shut)[0], idea.reach(idea.streets, shut)[0]
        a, b = done[shut]
        early += [(stage, n) for n in sorted(b - a - set(extra))]
        late += [(stage, n) for n in sorted((a & set(idea.stops)) - b)]
        for n in extra:
            if n in b:
                opens.setdefault(n, stage)
    return early, late, opens


# Rua em volta do predio inteiro: o exportador nao mede o lado de fora.
STREET = [(-20, 12.1, 14, 26), (-20, -30, -14.6, 12.1), (-14.6, 3.3, -8.2, 12.1), (-14.6, -30, -8.2, -10.8),
          (-8.2, -30, -3.2, -14.2), (-3.2, -30, 3.2, -24.6), (3.2, -30, 8.2, -16.1), (8.2, -30, 14, 12.1)]
OUTSIDE = [(1.5, 0, 23), (-11, 0, 6), (10, 0, -13), (-17, 0, -4), (-11, 0, -14), (0, 0, -27)]
SHARED = {"Copa": (5, 0, 1), "Almoxarifado": (-5, 0, -4), "Pessoal": (5, 4.2, 7.5), "Torre no terreo": (-11, 0, -4)}


def door_table(data, third, under):
    """{nome: (grupo, (x, y, z, folha ao longo de z?))} do jogo atual."""
    out = {"emergency": (0, (2, 0, -13.4, True))}
    for d in data["doors"]:
        (x, y, z), across = d["at"], abs(abs(d["yaw"]) - 1.57) < 0.1
        if d["id"] not in LOCKS:
            continue
        if abs(x) < 20:
            out[d["id"]] = 0, (x, y, z, across)
        elif x > 0:
            g, p = third(x - 160, z)
            out[d["id"]] = g, (*p, across)
        else:
            g, p = under(x + 160, z)
            out[d["id"]] = g, (*p, not across)  # o subsolo atual esta girado 90 graus
    return out


def check(now, idea, data, routes_now, routes_next, grid, groups_now, groups_next, top, deep, third, under, new_rooms):
    street = [{"k": "floor", "l": 0, "b": [a, -0.2, b, c, 0, d]} for a, b, c, d in STREET]
    now, idea = now + street, idea + street
    stops = lambda routes: {f"{c['t'][:6]} {s['n']}": (s["g"], tuple(s["at"])) for c in routes for s in c["stops"]}
    shared = {n: (0, p) for n, p in SHARED.items()}
    doors = door_table(data, third, under)
    grids = {g: grid(now, g, groups_now) for g in set(groups_now.values())}
    links = {"landing": (0, (-13, 2.1, -9)), "gate": third(0, 10), "door": (0, (-9.3, 0, -4)), "hall": under(0, 6)}
    a = Plan(grids, doors, {**stops(routes_now), **shared, **links}, OUTSIDE, PORTALS)
    moved = {
        "research_portal": (-8.8, 4.2, -7.8, False), "research_gate": (-1.5, top, -4.1, True), "basement_portal": (-9.3, 0, -9, True),
        "rh": (-1.5, top, 0, True), "hist_archive": (-1.5, top, -10, True), "observation": (1.5, top, 1, True), "equipment": (6.6, top, -3, False),
        "servers": (-1.5, deep, 1, True), "maintenance": (1.5, deep, 0, True), "core": (0, deep, 4, False), "patio": (-8.95, 0, 3.1, False)}
    grids = {0: grid(idea, 0, groups_next)}
    b = Plan(grids, {n: (0, moved.get(n, d)) for n, (_, d) in doors.items()} | {"patio": (0, moved["patio"])},
             {**stops(routes_next), **shared, **new_rooms}, OUTSIDE, solids={0: columns(idea, 0, groups_next)})
    return a, b, *report(a, b, new_rooms)


def forced(plan):
    """Trechos em que o roteiro obriga um caminho, partindo de dentro. Devolve o que furou."""
    guard, tower, back = "Cap. 2 Segurança", "Torre no terreo", "Cap. 3 Volta pela escada"

    def go(start, stage, shut=(), free=()):
        return plan.reach([plan.stops[start]], (shut_at(stage) | set(shut)) - set(free))[0]

    fifteen = go("Cap. 2 Sala de reuniões", 15)
    chase = go("Cap. 4 Contenção", 34, free=["research_portal"])
    rules = {
        "15: a escada de servico leva ao terreo": tower in fifteen,
        "15: ninguem chega a seguranca antes de descer": guard not in fifteen,
        "15: a escada de servico e o unico caminho": tower not in go("Cap. 2 Sala de reuniões", 15, ["service_upper"]),
        "25: nao da para fugir do corredor repetido": back not in go("Cap. 3 Arquivo Histórico", 25),
        "33: nao da para sair antes de desligar os terminais": back not in go("Cap. 4 Contenção", 33),
        "34: a fuga chega a seguranca": guard in chase,
        "34: a fuga nao abre o subsolo": "Cap. 5 Laboratório" not in chase,
    }
    return [name for name, ok in rules.items() if not ok]
