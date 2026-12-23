"""Anda pela planta do mapa_sketch.py: rota dos capitulos e salas sem acesso.

Grade de 25 cm. Uma celula serve se tem piso e nenhuma parede entre o joelho e a
cabeca; subir ou descer mais que um degrau nao conta como passagem.
ponytail: moveis e portas trancadas nao bloqueiam; isto prova a planta, nao a cena.
"""
from collections import deque

CELL, RADIUS, STEP = 0.25, 0.28, 0.45
# No jogo atual, subsolo (2) e pesquisa (3) ficam longe do predio: a troca e por porta de transicao.
APART = {0: 0, 1: 0, 4: 0, 2: 2, 3: 3}
JOINED = dict.fromkeys(range(5), 0)


def grid(boxes, group, groups):
    floors, solids = {}, {}
    for b in boxes:
        if groups[b["l"]] != group or b["k"] in ("prop", "ceil"):
            continue
        x0, y0, z0, x1, y1, z1 = b["b"]
        walkable = b["k"] in ("floor", "step")
        grow = {"floor": 0.1, "step": 0}.get(b["k"], RADIUS)  # 10 cm: juntas entre lajes na soleira
        target, value = (floors, y1) if walkable else (solids, (y0, y1))
        for i in range(int((x0 - grow) // CELL) + 1, int((x1 + grow) // CELL) + 1):
            for j in range(int((z0 - grow) // CELL) + 1, int((z1 + grow) // CELL) + 1):
                target.setdefault((i, j), set()).add(value)
                if walkable:
                    solids.setdefault((i, j), set()).add((y0, y1))  # laje e lance tambem batem na cabeca
    out = {}
    for cell, tops in floors.items():
        free = [y for y in sorted(tops) if not any(a < y + 1.7 and b > y + 0.5 for a, b in solids.get(cell, ()))]
        if free:
            out[cell] = free
    return out


def near(cells, point, reach=1.6):
    x, y, z = point
    best = None
    r = int(reach / CELL) + 1
    ci, cj = round(x / CELL), round(z / CELL)
    for i in range(ci - r, ci + r + 1):
        for j in range(cj - r, cj + r + 1):
            for top in cells.get((i, j), ()):
                d = (i * CELL - x) ** 2 + (j * CELL - z) ** 2 + 4 * (top - y) ** 2
                if abs(top - y) < 0.5 and (best is None or d < best[0]):
                    best = (d, (i, j, top))
    return best and best[1]


def around(cells, node):
    i, j, y = node
    for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for top in cells.get((i + di, j + dj), ()):
            if abs(top - y) <= STEP:
                yield i + di, j + dj, top


def flood(cells, start, goal=None):
    came, queue = {start: None}, deque([start])
    while queue:
        node = queue.popleft()
        if node == goal:
            break
        for other in around(cells, node):
            if other not in came:
                came[other] = node
                queue.append(other)
    return came


def straight(cells, a, b):
    """Linha reta livre, no mesmo piso."""
    if abs(a[2] - b[2]) > 0.02:
        return False
    n = max(abs(a[0] - b[0]), abs(a[1] - b[1])) * 2
    return all(any(abs(t - a[2]) < 0.05 for t in cells.get((round(a[0] + (b[0] - a[0]) * k / n), round(a[1] + (b[1] - a[1]) * k / n)), ()))
               for k in range(n + 1)) if n else True


def walk(cells, a, b):
    came = flood(cells, a, b)
    if b not in came:
        return None
    path = [b]
    while came[path[-1]]:
        path.append(came[path[-1]])
    path.reverse()
    out, i = [path[0]], 0
    while i < len(path) - 1:
        j = next((k for k in range(min(len(path) - 1, i + 160), i + 1, -1) if straight(cells, path[i], path[k])), i + 1)
        out.append(path[j])
        i = j
    return [[round(i * CELL, 2), round(y, 2), round(j * CELL, 2)] for i, j, y in out]


def places_now(basement):
    def under(x, z):
        px, pz = basement(x, z)
        return 2, (px, -6.3, pz)

    third = lambda x, z: (3, (x - 13, 4.9, z - 26.73))
    return {"landing": (0, (-13, 2.1, -9)), "third": third, "gate": third(0, 6), "door": (0, (-9.3, 0, -4)), "hall": under(0, 6), "lab": under(-4, 4),
            "profiles": under(-4, -4.5), "control": under(4, 3), "servers": under(-4, -14.5), "maintenance": under(4, -15), "core": under(0, -24)}


def places_next(top, deep):
    under = lambda x, z: (0, (x, deep, z))
    return {"landing": (0, (-8.6, 4.2, -8.8)), "third": lambda x, z: (0, (x, top, z)), "gate": (0, (0, top, -4)), "door": (0, (-8.7, 0, -9)), "hall": under(0, -11),
            "lab": under(0, -18), "profiles": under(-4, -5), "control": under(4, -9), "servers": under(-4, 1), "maintenance": under(4, 0), "core": under(0, 7)}


def chapters(boxes, at, groups):
    """Paradas de cada capitulo, tiradas dos roteiros em docs/ e das posicoes no codigo."""
    up = lambda x, z: (0, (x, 4.2, z))
    down = lambda x, z: (0, (x, 0, z))
    third, landing = at["third"], at["landing"]
    guard, tech = down(-5.5, 1), down(-4, -10)
    emergency, it = down(1.2, -13.4), up(-4, 2)
    plan = [
        ("Cap. 1 · O Primeiro Turno", [
            ("Entrada", down(0, 11)), ("Envelope", down(-4.8, 6.6)), ("Segurança", guard), ("Arquivo", down(4, -5)),
            ("Saída de emergência", emergency), ("Volta à segurança", guard), ("Quadro de energia", tech), ("Nota na administração", up(-4, -9)),
            ("Fusível na TI", it), ("Religar a energia", tech), ("Segurança", guard), ("Telefone da recepção", down(-2, 7))]),
        ("Cap. 2 · Registros Incompletos", [
            ("Segurança", guard), ("Escada principal", down(-1.5, -17)), ("CAM-04", up(0, 0)), ("Porta das batidas", up(-0.9, -4)),
            ("Rack na TI", it), ("Sala de reuniões", up(4, -2)), ("Segurança", guard)]),
        ("Cap. 3 · O Funcionário Ausente", [
            ("Segurança", guard), ("Porta que não existia", landing), ("Corredor de pesquisa", at["gate"]), ("RH", third(-4, 0)),
            ("Arquivo Histórico", third(-4, -10)), ("Observação", third(4, 1)), ("Equipamentos", third(6.6, -5)),
            ("Corredor repetido", third(0, -8)), ("Volta pela escada", landing), ("Segurança", guard)]),
        ("Cap. 4 · O Protocolo", [
            ("Segurança", guard), ("Porta de emergência", emergency), ("CAM-00", guard), ("Escada de serviço", landing),
            ("Recepção que não existe", third(0, -12.5)), ("RH: Augusto", third(-4, 0)), ("Síntese vocal", third(-4, -10)),
            ("Contenção", at["gate"]), ("Fuga pela escada", landing), ("Segurança", guard)]),
        ("Cap. 5 · Última Transmissão", [
            ("Porta do subsolo", at["door"]), ("Contenção", at["hall"]), ("Laboratório", at["lab"]), ("Perfis", at["profiles"]),
            ("Sala de controle", at["control"]), ("Servidores", at["servers"]), ("Manutenção", at["maintenance"]), ("Núcleo", at["core"])]),
    ]
    cells = {g: grid(boxes, g, groups) for g in set(groups.values())}
    out, blocked = [], []
    for title, stops in plan:
        legs, previous = [], None
        marks = []
        for name, (group, point) in stops:
            node = near(cells[group], point)
            assert node, f"{title}: {name} nao tem piso livre"
            at = [round(node[0] * CELL, 2), round(node[2], 2), round(node[1] * CELL, 2)]
            marks.append({"n": name, "at": at, "g": group})
            if previous:
                old_group, old_node, old_at, old_name = previous
                path = walk(cells[group], old_node, node) if group == old_group else None
                if group == old_group and path is None:
                    blocked.append(f"{title}: {old_name} -> {name}")
                legs.append({"p": path or [old_at, at], "hop": path is None, "g": [old_group, group]})
            previous = group, node, at, name
        out.append({"t": title, "stops": marks, "legs": legs})
    return out, blocked


def closed_rooms(boxes, rooms, groups, third):
    """Marca o ponto de entrada ('p') de cada sala e devolve as inacessiveis."""
    base = {0: 0, 1: 4.2, 2: -6.3, 3: third}
    seeds = {0: (0, 0, 11), 2: None, 3: None}
    closed = []
    for group in sorted(set(groups.values())):
        cells = grid(boxes, group, groups)
        mine = [r for r in rooms if groups[r["l"]] == group]
        reached = flood(cells, near(cells, seeds[group])) if seeds[group] else None
        for r in mine:
            x0, z0, x1, z1 = r["r"]
            nodes = [(i, j, y) for (i, j), tops in cells.items() for y in tops
                     if x0 < i * CELL < x1 and z0 < j * CELL < z1 and abs(y - base[r["l"]]) < 1.9]
            if not nodes:
                continue
            middle = lambda n: ((n[0] * CELL - (x0 + x1) / 2) ** 2 + (n[1] * CELL - (z0 + z1) / 2) ** 2 + 9 * (n[2] - base[r["l"]]) ** 2)
            i, j, y = min(nodes, key=middle)
            r["p"] = [round(i * CELL, 2), round(y, 2), round(j * CELL, 2)]
            if reached is not None and (i, j, y) not in reached:
                closed.append(r["n"])
    return closed
