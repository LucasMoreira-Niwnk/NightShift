"""Todos os objetos do jogo, com tipo, andar, sala e forma leve, para a aba Objetos do mapa.

Usado por mapa_sketch.py. Le .local/map-export.json; nada aqui altera o jogo.
Eixos de saida iguais aos do mapa: x+ leste, z+ sul, y altura.
"""
import base64
import collections
import re

import numpy as np

import mapa_sketch as sketch

G, U, SUB, REC, _, OUT, APART = range(7)
MAX_TRIS = 420

# tipo: (grupo, movel que ocupa a sala)
TYPES = {
    "Mesa": ("Móveis", 1), "Cadeira": ("Móveis", 1), "Banco": ("Móveis", 1), "Estante": ("Móveis", 1),
    "Arquivo de aço": ("Móveis", 1), "Armário": ("Móveis", 1),
    "Computador e monitor": ("Equipamentos", 0), "Rack e servidor": ("Equipamentos", 1), "Impressora": ("Equipamentos", 0),
    "Telefone": ("Equipamentos", 0), "Rádio e gravador": ("Equipamentos", 0), "Quadro elétrico e painel": ("Equipamentos", 0),
    "Câmera": ("Equipamentos", 0), "Tripé": ("Equipamentos", 1),
    "Livros": ("Papéis", 0), "Pasta e caderno": ("Papéis", 0), "Papel e envelope": ("Papéis", 0), "Material de escritório": ("Papéis", 0),
    "Placa e letreiro": ("Nas paredes", 0), "Quadro, mapa e aviso": ("Nas paredes", 0), "Relógio": ("Nas paredes", 0), "Persiana": ("Nas paredes", 0),
    "Luz de teto": ("Luzes", 0), "Luz de parede": ("Luzes", 0), "Luz de emergência": ("Luzes", 0), "Luminária de mesa": ("Luzes", 0), "Poste": ("Luzes", 0),
    "Caixa de papelão": ("Apoio", 1), "Extintor": ("Apoio", 0), "Vassoura": ("Apoio", 0), "Lixeira": ("Apoio", 1), "Vaso de planta": ("Apoio", 1),
    "Chave, fusível e lanterna": ("Apoio", 0),
    "Arbusto": ("Rua", 0), "Árvore": ("Rua", 0), "Carro": ("Rua", 0), "Rua e calçada": ("Rua", 0), "Fachada": ("Rua", 0),
    "Porta": ("Construção", 0), "Corrimão e escada": ("Construção", 0), "Moldura de janela": ("Construção", 0),
    "Acabamento de parede": ("Construção", 0), "Fio e cano": ("Construção", 0), "Peça solta": ("Construção", 0),
    # Tipo novo entra sempre no fim: mapa_corrigidos.json guarda o numero do tipo.
    "Cozinha e banheiro": ("Móveis", 1), "Aparelho e carrinho": ("Equipamentos", 1), "Ferramenta e limpeza": ("Apoio", 0), "Objeto largado": ("Apoio", 0),
}
ORDER = list(TYPES)

ASSETS = {  # pedaco do nome do modelo: (tipo, nome)
    "metal_office_desk": ("Mesa", "Mesa de escritório"), "SchoolChair": ("Cadeira", "Cadeira"), "painted_wooden_bench": ("Banco", "Banco de madeira"),
    "wooden_bookshelf": ("Estante", "Estante de madeira"), "drawer_cabinet": ("Arquivo de aço", "Arquivo de aço"),
    "crt_monitor": ("Computador e monitor", "Monitor de tubo"), "office_printer": ("Impressora", "Impressora"), "office_phone": ("Telefone", "Telefone de mesa"),
    "vintage_radio": ("Rádio e gravador", "Rádio antigo"), "power_box": ("Quadro elétrico e painel", "Quadro de força"),
    "security_camera": ("Câmera", "Câmera de segurança"), "book_encyclopedia": ("Livros", "Livros encadernados"), "books": ("Livros", "Fileira de livros"),
    "binder_notebook": ("Pasta e caderno", "Fichário"), "stationery": ("Material de escritório", "Papelaria"),
    "office_notepads": ("Material de escritório", "Blocos de anotação"), "clipboard": ("Material de escritório", "Prancheta"),
    "mounted_fluorescent": ("Luz de teto", "Lâmpada fluorescente"), "industrial_wall_lamp": ("Luz de parede", "Luminária industrial"),
    "desk_lamp": ("Luminária de mesa", "Luminária de mesa"), "street_lamp": ("Poste", "Poste de rua"),
    "cardboard_box": ("Caixa de papelão", "Caixa de papelão"), "fire_extinguisher": ("Extintor", "Extintor"), "plastic_broom": ("Vassoura", "Vassoura"),
    "trashcan": ("Lixeira", "Lixeira"), "potted_plant": ("Vaso de planta", "Vaso de planta"), "led_flashlight": ("Chave, fusível e lanterna", "Lanterna"),
    "shrub": ("Arbusto", "Arbusto"), "pine_sapling": ("Árvore", "Pinheiro"), "sedan": ("Carro", "Carro"),
    "interior_door": ("Porta", "Porta de emergência, lado de fora"), "desktop_pc": ("Computador e monitor", "Gabinete de computador"),
    "computerKeyboard": ("Computador e monitor", "Teclado"), "computerMouse": ("Computador e monitor", "Mouse"), "coatRack": ("Objeto largado", "Cabideiro"),
}
ITEMS = {  # tipo: ids do jogo; o que falta aqui cai no tipo do modelo que o item usa
    "Papel e envelope": r"envelope|envelope_\d+|report|repair_note|admin_notice|network_log|meeting_minutes|access_log|henrique_photo|test_sheet|"
                        r"export_note_\d|incident_doc_\d|handover|staff_register|it_cabinet_note",
    "Quadro, mapa e aviso": r"diagram|emergency_map|hr_poster|corkboard",
    "Quadro elétrico e painel": r"breakers|research_breakers|network_patch|door_panel|power_meter|export_panel|test_switch",
    "Rack e servidor": r"sv2_module", "Fio e cano": r"rack_glass", "Computador e monitor": r"it_terminal|meeting_terminal|profile_\d|lab_terminal",
    "Porta": r"emergency|knock_door|voice_door|loop_side", "Armário": r"it_cabinet", "Rádio e gravador": r"recorder|test_audio",
    "Chave, fusível e lanterna": r"fuse\d+|fuse_slot|personnel_key|it_key|flashlight", "Arquivo de aço": r"augusto_drawer|test_drawer",
    "Peça solta": r"equipment_floor", "Câmera": r"cam0\d",
}
# Pecas do desgaste (game/scripts/abandono) feitas por codigo: nome do grupo -> (tipo, nome).
# Papel no chao, lasca de reboco, poeira e mancha nao entram: sao acabamento, nao objeto.
WORN = re.compile(r"(?:.*/)?Abandono_(\w+)(?=/)")
MADE = {
    "PiaDaCopa": ("Cozinha e banheiro", "Pia da copa com louça"), "Geladeira": ("Cozinha e banheiro", "Geladeira"),
    "Garrafao": ("Cozinha e banheiro", "Garrafão de água"), "Bebedouro": ("Cozinha e banheiro", "Bebedouro"),
    "Vaso": ("Cozinha e banheiro", "Vaso sanitário"), "Lavatorio": ("Cozinha e banheiro", "Bancada com cubas"),
    "Espelho": ("Cozinha e banheiro", "Espelho"), "Divisoria": ("Cozinha e banheiro", "Divisória de cabine"),
    "Montante": ("Cozinha e banheiro", "Divisória de cabine"), "PortaCabine": ("Cozinha e banheiro", "Porta de cabine"),
    "PortaNoChao": ("Cozinha e banheiro", "Porta de cabine caída"), "Toalheiro": ("Cozinha e banheiro", "Toalheiro"),
    "SuportePapel": ("Cozinha e banheiro", "Suporte de papel vazio"), "Tanque": ("Cozinha e banheiro", "Tanque"),
    "Bancada": ("Mesa", "Bancada de trabalho"), "Mesinha": ("Mesa", "Mesinha"), "MesaDeControle": ("Mesa", "Mesa de controle"),
    "Armario": ("Armário", "Armário dos vigias"), "Aparador": ("Armário", "Aparador"), "ArmarioDeVidro": ("Armário", "Armário de vidro"),
    "ArmarioDeFitas": ("Armário", "Arquivo de fitas"), "EstanteLimpeza": ("Estante", "Estante de limpeza"),
    "Balde": ("Ferramenta e limpeza", "Balde"), "BaldeEsfregao": ("Ferramenta e limpeza", "Balde com esfregão"),
    "BaldeComEsfregao": ("Ferramenta e limpeza", "Balde com esfregão"), "Escada": ("Ferramenta e limpeza", "Escada dobrável"),
    "PainelDeFerramentas": ("Ferramenta e limpeza", "Painel de ferramentas"), "Carretel": ("Fio e cano", "Carretel de cabo"), "Duto": ("Fio e cano", "Duto solto"),
    "QuadroBranco": ("Quadro, mapa e aviso", "Quadro branco"), "Cavalete": ("Quadro, mapa e aviso", "Cavalete com bloco"),
    "MolduraVazia": ("Quadro, mapa e aviso", "Moldura vazia"), "LampadaQueimada": ("Luz de teto", "Lâmpada queimada"),
    "CarrinhoDeInstrumentos": ("Aparelho e carrinho", "Carrinho de instrumentos"), "CarrinhoHospitalar": ("Aparelho e carrinho", "Carrinho hospitalar"),
    "AparelhoDeMedicao": ("Aparelho e carrinho", "Aparelho de medição"), "Mala": ("Objeto largado", "Maleta de equipamento"),
    "Cafe": ("Objeto largado", "Garrafa de café e copos"), "Roupa": ("Objeto largado", "Uniforme"), "Dobrado": ("Objeto largado", "Uniforme dobrado"),
    "PortaGuardaChuva": ("Objeto largado", "Porta-guarda-chuva"), "CapachoEnrolado": ("Objeto largado", "Capacho enrolado"),
    "FitasEspalhadas": ("Objeto largado", "Fitas no chão"), "FitasEmpilhadas": ("Objeto largado", "Fitas empilhadas"),
    "CaixaDesmanchada": ("Caixa de papelão", "Caixa desmanchada pela umidade"), "CabecaDoTripe": ("Tripé", "Tripé sem câmera"),
    "CaixaAberta": ("Caixa de papelão", "Caixa aberta com fitas"), "CaixaAbertaSul": ("Caixa de papelão", "Caixa aberta com fitas"),
    "CaixaDeBaixo": ("Caixa de papelão", "Caixa de equipamento fechada"), "CaixaDeCima": ("Caixa de papelão", "Caixa de equipamento fechada"), "PilhaDePastas": ("Pasta e caderno", "Pilha de pastas"),
    "PilhaMenor": ("Pasta e caderno", "Pilha de pastas"), "CalhaDeCabos": ("Fio e cano", "Calha de cabos"), "CaixaDeLigacao": ("Fio e cano", "Caixa de ligação"),
    "LuminariaDeTeto": ("Luz de teto", "Luminária do Núcleo"), "VisorDeCela": ("Porta", "Visor de cela"),
}
# Cores de pecas que so completam outro objeto: chapa de placa, tela de monitor, lampada acesa.
GLOW = ([0.06, 0.1, 0.09], [0.1, 0.5, 0.3], [0.01, 0.01, 0.01], [1, 0.85, 0.6])
# Nos que so agrupam; o filho direto e o objeto.
CONTAINERS = sorted((
    "", "SecondFloor", "LuzesIndependentes", "Stairwells", "Stairwells/AcabamentoEscadariaPrincipal", "VesperExterior", "VesperExterior/AbandonedFacadeDetails",
    "VesperExterior/FacadeStructure", "VesperExterior/FoundationNeglect", "SetorSemRegistro", "SetorSemRegistro/PesquisaComportamental",
    "SetorSemRegistro/CorredorRepetido", "SetorSemRegistro/RecepcaoReproduzida", "SubsoloMimesis", "SubsoloMimesis/Subsolo", "SubsoloMimesis/Subsolo/Nucleo",
    "SubsoloMimesis/SalaBranca", "SubsoloMimesis/SalaDeSimulacao", "SubsoloMimesis/SalasDasTransmissoes", "SubsoloMimesis/SalasDasTransmissoes/TransmissaoA",
    "SubsoloMimesis/SalasDasTransmissoes/TransmissaoB", "SubsoloMimesis/SalasDasTransmissoes/TransmissaoC", "NovasSalas", "NovasSalas/Almoxarifado",
    "NovasSalas/ArmarioTI", "NovasSalas/CopaFuncionarios", "NovasSalas/SalaPessoal", "Ambientacao", "Ambientacao/AmbientacaoTerreo", "Ambientacao/Ambientacao2Andar",
    *(f"Ambientacao/AmbientacaoTerreo/{n}" for n in ("Copa", "Almoxarifado", "Seguranca", "Recepcao", "Corredor", "Tecnica", "Arquivo")),
    "Ambientacao/Ambientacao2Andar/Pessoal", "Ambientacao/Ambientacao2Andar/Corredor"), key=len, reverse=True)

# Onde falta objeto. w: 2 sem movel, 1 falta alguma coisa, 0 sala fechada. "zero" e "has" sao conferidos na medicao.
def names(text):
    """Separa os tipos por virgula, respeitando os tipos que tem virgula no nome."""
    return [t for t in TYPES if re.search(rf"(^|, ){re.escape(t)}(, |$)", text)]


def gap(level, room, w, zero, has, now, add):
    return dict(l=level, n=room, w=w, zero=names(zero), has=names(has), now=now, add=add)


# Vazia desde 27/12/2026: as 22 faltas foram resolvidas. Exemplo de linha:
# gap(G, "Copa", 1, "Cadeira", "Mesa", "Tem mesa, mas nenhuma cadeira.", "Duas cadeiras."),
LACK = [
]
FIXED = [n for n, (_, solid) in TYPES.items() if solid]

TURN = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float)  # subsolo: basement_now()
# Cenas que o jogo guarda longe do predio, postas lado a lado: (teste, sala, centro no jogo, centro no desenho)
SCENES = [
    ("Corredor que se repete", (160, -114), (-25, -6), (1.6, 14.1)), ("Recepção que se repete", (160, 109.5), (-12, -6), (8.1, 5.6)),
    ("Sala da CAM-00", (-160, -100), (2, -12), (3.1, 3.1)), ("Sala branca", (-160, 100), (11, -12), (3.1, 3.1)),
    ("Transmissão A", (-174, -175), (1, 0), (2.7, 2.7)), ("Transmissão B", (-160, -175), (10, 0), (2.7, 2.7)), ("Transmissão C", (-146, -175), (19, 0), (2.7, 2.7)),
]
APART_Y = -13.0


def storey(y):
    """Andar pela altura, dentro do predio."""
    return REC if y >= 8 else U if y >= 3.9 else G


def zone(x, z):
    """Andar (None = depende da altura, ver storey), giro e deslocamento do jogo para o desenho."""
    if abs(x) < 100:
        return None, np.eye(3), np.zeros(3)
    if x < -100 and -40 < z < 20:
        return SUB, TURN, np.array([9.56, -6.3, 156])
    _, (gx, gz), (dx, dz), _ = min(SCENES, key=lambda s: abs(s[1][0] - x) + abs(s[1][1] - z))
    return APART, np.eye(3), np.array([dx - gx, APART_Y, dz - gz])


def rooms(data):
    """Salas de cada andar no mapa atual, uma a uma tambem no subsolo."""
    def rect(level, name, x0, z0, x1, z1, wx):
        _, turn, move = zone(wx, 0)
        a, b = (turn @ np.array([wx + x, 0, z]) + move for x, z in ((x0, z0), (x1, z1)))
        return dict(l=level, n=name, bad=0, r=[round(float(v), 2) for v in (min(a[0], b[0]), min(a[2], b[2]), max(a[0], b[0]), max(a[2], b[2]))])
    out = [dict(r, bad=0) for r in sketch.rooms_now(data) if r["l"] in (G, U, REC)]
    out += [rect(SUB, *r, -160) for r in (
        ("Escadaria do subsolo", -2.5, 8, 2.5, 18), ("Contenção", -1.5, -20, 1.5, 8), ("Laboratório", -9, 0, -1.5, 8), ("Perfis", -9, -9, -1.5, 0),
        ("Servidores", -9, -20, -1.5, -9), ("Sala de controle", 1.5, -2, 9, 8), ("Manutenção", 1.5, -20, 9, -10), ("Núcleo", -5, -32, 5, -20))]
    out += [dict(l=APART, n=n, bad=0, r=[dx - w, dz - d, dx + w, dz + d]) for n, _, (dx, dz), (w, d) in SCENES]
    return out


# ------------------------------------------------------------------ formas
def light_shape(points, faces, limit):
    """Junta vertices numa grade ate caber no limite. Devolve pontos 0..1000, triangulos e arestas vivas."""
    low, size = points.min(0), np.maximum(np.ptp(points, 0), 1e-6)
    unit = (points - low) / size
    for cells in (48, 40, 32, 26, 21, 17, 14, 11, 9, 7, 5):
        keys = np.minimum((unit * np.maximum(2, np.round(cells * size / size.max()))).astype(int), 60) @ np.array([1, 64, 4096])
        _, index = np.unique(keys, return_inverse=True)
        tris = index[faces]
        tris = tris[(tris[:, 0] != tris[:, 1]) & (tris[:, 1] != tris[:, 2]) & (tris[:, 0] != tris[:, 2])]
        _, first = np.unique(np.sort(tris, 1), axis=0, return_index=True)
        tris = tris[np.sort(first)]
        if len(tris) <= limit:
            break
    count = np.bincount(index)
    merged = np.stack([np.bincount(index, unit[:, i]) / count for i in range(3)], 1)
    real = merged * size
    normal = np.cross(real[tris[:, 1]] - real[tris[:, 0]], real[tris[:, 2]] - real[tris[:, 0]])
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
    owners = collections.defaultdict(list)
    for t, (a, b, c) in enumerate(tris):
        for edge in ((a, b), (b, c), (c, a)):
            owners[min(edge), max(edge)].append(t)
    sharp = [e for e, ts in owners.items() if len(ts) == 1 or len(ts) == 2 and abs(normal[ts[0]] @ normal[ts[1]]) < 0.75]
    used = sorted({int(v) for v in tris.flat})
    where = {v: i for i, v in enumerate(used)}
    return dict(p=[int(round(v * 1000)) for v in merged[used].flat], f=[where[int(v)] for v in tris.flat],
                e=[where[int(v)] for e in sharp for v in e]), low, size


def prism(corners):
    """Prisma reto de altura 0..1000 (y) sobre um contorno em x/z."""
    n = len(corners)
    p = [v for y in (0, 1000) for x, z in corners for v in (x, y, z)]
    f = [v for i in range(n) for j in [(i + 1) % n] for v in (i, j, i + n, j, j + n, i + n)]
    f += [v for k in (0, n) for i in range(1, n - 1) for v in (k, k + i, k + i + 1)]
    e = [v for i in range(n) for j in [(i + 1) % n] for v in ((i, j, i + n, j + n) + ((i, i + n) if n < 6 else ()))]
    return dict(p=p, f=f, e=e)


CUBE = prism([(0, 0), (1000, 0), (1000, 1000), (0, 1000)])
ROUND = prism([(round(500 + 500 * np.cos(a)), round(500 + 500 * np.sin(a))) for a in np.arange(8) * np.pi / 4])
WEDGE = dict(p=[0, 0, 0, 1000, 0, 0, 500, 1000, 0, 0, 0, 1000, 1000, 0, 1000, 500, 1000, 1000],
             f=[0, 2, 1, 3, 4, 5, 0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4, 2, 0, 3, 2, 3, 5], e=[0, 1, 1, 2, 2, 0, 3, 4, 4, 5, 5, 3, 0, 3, 1, 4, 2, 5])
SOLID = {"CylinderMesh": 1, "SphereMesh": 1, "PrismMesh": 2}


# ------------------------------------------------------------------ objetos
def split(path):
    """(no agrupador, objeto) ou (no agrupador, None) para peca solta."""
    if path.startswith("../"):
        return "", path.split("/")[1]
    if worn := WORN.match(path):
        rest = path[worn.end() + 1:].split("/")
        return worn[0], (rest[0] if len(rest) > 1 else None)
    for c in CONTAINERS:
        if not c or path.startswith(c + "/"):
            rest = path[len(c) + 1 if c else 0:].split("/")
            return c, (rest[0] if len(rest) > 1 else None)


def by_asset(asset):
    return next(v for k, v in ASSETS.items() if k in asset)


def loose_type(where, mesh, b, room):
    """Tipo e nome de uma peca feita por codigo, pelo lugar, cor e medida."""
    s = sorted(b[i + 3] - b[i] for i in range(3))
    tall, color, maker = b[4] - b[1], mesh["color"], mesh["maker"]
    if WORN.match(where + "/"):
        if where.endswith("_recepcao") and mesh["shape"] == "BoxMesh":
            return "Quadro, mapa e aviso", "Quadro de chaves vazio"
        if where.endswith("_sanitarios_segundo") and mesh["shape"] == "BoxMesh":
            return "Objeto largado", "Caco do espelho"
        return "Fio e cano", "Cano aparente" if where.endswith("_subsolo") else "Fio solto"
    if maker in ("building_exterior", "facade_details"):
        return ("Fachada", "Detalhe da fachada") if "Facade" in where or "Neglect" in where or b[4] > 2.5 else ("Rua e calçada", "Meio-fio, cerca ou calçada")
    if where == "LuzesIndependentes":
        return "Luz de emergência", "Luz de emergência"
    if maker == "folded_stairs":
        return "Corrimão e escada", "Peça da escada"
    if mesh["shape"] == "CylinderMesh":
        return "Fio e cano", "Fio"
    if color == [0.58, 0.49, 0.24]:
        return "Corrimão e escada", "Faixa amarela do degrau"
    if color == [0.2, 0.22, 0.2] or color == [0.85, 0.85, 0.8] and tall < 0.1:
        return "Luz de teto", "Luminária"
    if color in ([0.16, 0.13, 0.09], [0.45, 0.47, 0.42], [0.42, 0.44, 0.4]) and s[2] < 0.6:
        return "Quadro, mapa e aviso", "Quadro na parede"
    if "Nucleo" in where or room == "Servidores" and s[2] < 2.3 and b[1] < 2.3:
        return "Rack e servidor", "Rack de servidor"
    if room == "Manutenção" and s[0] > 0.5:
        return "Armário", "Armário de metal"
    if color == [0.08, 0.09, 0.09]:
        return "Quadro elétrico e painel", "Teclado da porta"
    if color == [0.95, 0.08, 0.04]:
        return "Quadro elétrico e painel", "Trava eletrônica da porta"
    if tall <= 0.12 and s[2] > 0.5:
        return "Acabamento de parede", "Friso"
    if abs(tall - 0.5) < 0.02 and abs(s[0] - 0.2) < 0.02:
        return "Acabamento de parede", "Verga de porta"
    if where.endswith(("SalaBranca", "SalaDeSimulacao")) or "Transmissao" in where:
        return ("Porta", "Porta de cenário") if tall > 2 else ("Moldura de janela", "Janela falsa")
    if room == "Escadaria do subsolo" or where.endswith("PesquisaComportamental") and room == "Lance extra":
        return "Corrimão e escada", "Peça da escada"
    if s[2] <= 0.24 and s[0] < 0.08 and tall <= 0.24:
        return "Peça solta", "Detalhe pequeno"
    if s[0] <= 0.42 and s[2] <= 2.7 and tall <= 2.3 and b[1] % 4.2 > 0.5:
        return "Moldura de janela", "Moldura de janela"
    return "Acabamento de parede", "Rodapé, lambri ou friso"


def touch(boxes, gap=0.03):
    """Grupos de pecas encostadas umas nas outras."""
    boxes = np.array(boxes)
    left, groups = set(range(len(boxes))), []
    while left:
        stack, group = [left.pop()], []
        while stack:
            i = stack.pop()
            group.append(i)
            near = np.all((boxes[:, :3] <= boxes[i, 3:] + gap) & (boxes[i, :3] <= boxes[:, 3:] + gap), 1)
            hit = [j for j in np.flatnonzero(near) if j in left]
            left.difference_update(hit)
            stack += hit
        groups.append(sorted(group))
    return groups


def collect(data):
    """Lista de objetos e formas."""
    shapes, slot = [CUBE, ROUND, WEDGE], {}
    for key, raw in data["shapes"].items():
        points = np.frombuffer(base64.b64decode(raw["p"]), "<f4").reshape(-1, 3).astype(float)
        faces = np.frombuffer(base64.b64decode(raw["f"]), "<i4").reshape(-1, 3)
        leafy = any(t in key for t in ("shrub", "pine", "plant"))
        shape, low, size = light_shape(points, faces, 260 if leafy else MAX_TRIS)
        slot[key] = (len(shapes), low, size)
        shapes.append(dict(shape, e=[]) if leafy else shape)
    known, out = rooms(data), []

    def room_at(level, x, z):
        return next((r["n"] for r in known if r["l"] == level and r["r"][0] <= x <= r["r"][2] and r["r"][1] <= z <= r["r"][3]), "")

    def scene_at(x, z):
        return min(SCENES, key=lambda s: abs(s[1][0] - x) + abs(s[1][1] - z))[0]

    def near_room(level, x, z):
        away = lambda r: max(r["r"][0] - x, x - r["r"][2], 0) + max(r["r"][1] - z, z - r["r"][3], 0)
        return min((r for r in known if r["l"] == level), key=away)["n"]

    def matrix(columns, origin, at):
        _, turn, move = zone(*at)
        m = np.column_stack([turn @ columns, turn @ origin + move])
        return [round(float(v), 4) for v in m.T.flat]

    def of_mesh(mesh):
        size = np.maximum(mesh["size"], 0.004)
        columns = np.array(mesh["basis"], float).T * size
        return [SOLID.get(mesh["shape"], 0), columns, np.array(mesh["center"]) - columns.sum(1) / 2, sketch.bounds(mesh), mesh]

    def of_model(model):
        index, low, size = slot[model["shape"]]
        basis = np.array(model["basis"], float).T
        low_corner = np.array(model["min"])
        return [index, basis * size, np.array(model["origin"]) + basis @ low, [*low_corner, *(low_corner + model["size"])], model]

    def add(kind, name, parts, note="", story=0, later=0):
        world = np.array([p[3] for p in parts])
        lo, hi = world[:, :3].min(0), world[:, 3:].max(0)
        mid = (lo + hi) / 2
        level, turn, move = zone(mid[0], mid[2])
        a, b = turn @ lo + move, turn @ hi + move
        lo2, hi2 = np.minimum(a, b), np.maximum(a, b)
        mid2 = (lo2 + hi2) / 2
        if level is None:
            inside = -14.6 < mid[0] < 8.4 and -24.6 < mid[2] < 12.3 and kind not in ("Fachada", "Rua e calçada", "Arbusto")
            level = OUT if not inside else storey(lo[1])
        base = {G: 0, U: 4.2, SUB: -6.3, REC: sketch.TOP, OUT: 0, APART: APART_Y}[level]
        room = scene_at(*mid[[0, 2]]) if level == APART else "Fora" if level == OUT else room_at(level, mid2[0], mid2[2])
        worn = any(WORN.match(p[4]["path"]) for p in parts if len(p) > 4 and "path" in p[4])
        room = room or level in (U, REC) and room_at({U: G, REC: U}[level], mid2[0], mid2[2]) or near_room(level, mid2[0], mid2[2])
        out.append(dict(t=ORDER.index(kind), l=level, n=name, d=note, r=room, s=story, w=later, a=int(worn),
                        b=[round(float(v), 2) for v in (*lo2, *hi2)], y=round(float(lo2[1] - base), 2),
                        g=[[p[0], *matrix(p[1], p[2], (mid[0], mid[2]))] for p in parts],
                        c=[round(float(v), 3) for v in mid], p=next((p[4]["path"] for p in parts if len(p) > 4 and "path" in p[4]), ""),
                        raw=[p[4] for p in parts if len(p) > 4]))

    def reach(o, at):
        """Distancia de um ponto do jogo ate a caixa do objeto no desenho."""
        level, turn, move = zone(at[0], at[2])
        p = turn @ np.array(at) + move
        return float(np.linalg.norm(np.maximum(0, np.maximum(np.array(o["b"][:3]) - p, p - np.array(o["b"][3:])))))

    items = {i["id"]: i for i in data["items"]}
    texts, groups, loose = collections.defaultdict(list), collections.defaultdict(lambda: ([], [])), collections.defaultdict(list)
    singles = []
    for label in data["labels"]:
        where, name = split(label["path"])
        if name is None:
            singles.append(label)
        else:
            texts[where, name].append(" ".join(label["text"].split()))
    for model in data["models"]:
        where, name = split(model["path"])
        groups[where, name][0].append(model)
    for mesh in data["meshes"]:
        where, name = split(mesh["path"])
        (loose[where] if name is None else groups[where, name][1]).append(mesh)

    def sign_text(meshes):
        """A chapa e o texto sao nos irmaos: casa pelo mais proximo."""
        centre = np.mean([m["center"] for m in meshes], 0)
        label = min(singles, key=lambda s: np.linalg.norm(centre - s["at"]), default=None)
        if label is None or np.linalg.norm(centre - label["at"]) > 0.35:
            return "Placa"
        singles.remove(label)
        return " ".join(label["text"].split())

    for (where, name), (models, meshes) in groups.items():
        text = " · ".join(texts.get((where, name), []))
        makers = {m["maker"] for m in meshes}
        plain = re.fullmatch(r"@?(.*?)(@\d+)?", name)[1]  # peca repetida ganha numero no jogo
        if WORN.match(where + "/") and plain in MADE and (not models or plain == "LampadaQueimada"):
            add(*MADE[plain], [*map(of_model, models), *map(of_mesh, meshes)])
        elif name == "SecurityComputer":
            add("Computador e monitor", "Terminal de vigilância (câmeras)", [*map(of_model, models), *map(of_mesh, meshes)], text, 1)
        elif name in items:
            asset = by_asset(models[0]["asset"]) if models else ("Peça solta", "")
            kind = next((k for k, ids in ITEMS.items() if re.fullmatch(ids, name)), asset[0])
            add(kind, items[name]["prompt"], [*map(of_model, models), *map(of_mesh, meshes)], text, 1)
        elif models:
            for i, model in enumerate(models):
                kind, title = by_asset(model["asset"])
                extra = [of_mesh(m) for m in meshes] if i == 0 else []
                if kind == "Câmera" and any(m["shape"] == "CylinderMesh" and m["size"][1] > 1 for m in meshes):
                    kind, title = "Tripé", "Câmera antiga no tripé"
                camera = re.match(r"CAM_0(\d)", name)
                add(kind, f"CAM-0{camera[1]}" if camera else title, [of_model(model), *extra])
        elif "wall_clock" in makers:
            face = max(meshes, key=lambda m: m["size"][0] * m["size"][2])
            add("Relógio", "Relógio de parede", [of_mesh(face)])
        elif "aged_sign" in makers or text and where.endswith("CorredorRepetido"):
            add("Placa e letreiro", text or sign_text(meshes), list(map(of_mesh, meshes)))
        elif re.search("Quadro|Calendario|Escala", name):
            add("Quadro, mapa e aviso", {"Quadro": "Quadro de avisos", "Calend": "Calendário", "Escala": "Escala de plantões"}[name[:6]], list(map(of_mesh, meshes)), text)
        elif name == "CadernoDePessoal":
            add("Pasta e caderno", "Caderno de pessoal", list(map(of_mesh, meshes)))
        elif len(meshes) == 20:
            add("Persiana", "Persiana sobre janela falsa", list(map(of_mesh, meshes)))
        elif makers == {"interactable"} and max(meshes[0]["size"]) > 1:
            add("Quadro, mapa e aviso", "Planta do prédio na parede", list(map(of_mesh, meshes)), text)
        elif makers == {"authored_fixture"}:
            add("Luz de teto", "Lâmpada fluorescente", list(map(of_mesh, meshes)))
        elif where.startswith("Stairwells"):
            add("Corrimão e escada", "Peça da escada", list(map(of_mesh, meshes)))
        elif where.startswith("VesperExterior"):
            add("Rua e calçada", "Meio-fio, cerca ou calçada", list(map(of_mesh, meshes)))
        elif where == "SetorSemRegistro" or where == "SubsoloMimesis":
            continue  # LED da camera: vai junto com ela no desenho
        elif where.endswith("CorredorRepetido"):
            add("Porta", "Porta de cenário", list(map(of_mesh, meshes)))
        else:
            raise SystemExit(f"objeto sem tipo: {where}/{name} {len(meshes)} pecas {makers}")

    # Pecas soltas: tira a estrutura, da tipo a cada uma e junta as encostadas do mesmo tipo.
    frame, bins = [], collections.defaultdict(list)
    for where, meshes in loose.items():
        for mesh in meshes:
            b = sketch.bounds(mesh)
            mid = [(b[i] + b[i + 3]) / 2 for i in (0, 2)]
            level, turn, move = zone(*mid)
            here = turn @ np.array([mid[0], b[1], mid[1]]) + move
            room = room_at(level if level is not None else storey(b[1]), here[0], here[2])
            if WORN.match(where + "/"):
                if mesh["shape"] != "PlaneMesh":  # poeira e acabamento
                    bins[(where, *loose_type(where, mesh, b, room), room)].append(mesh)
                continue
            shape = sketch.classify(b)
            big = max(b[3] - b[0], b[5] - b[2]) > 2.9 and (b[4] - b[1] > 0.9 or min(b[3] - b[0], b[5] - b[2]) > 0.9)
            if mesh["maker"] in ("building_exterior", "facade_details"):
                if level is None and shape == "floor" and b[4] < 0.4 and (b[3] - b[0]) * (b[5] - b[2]) > 30:
                    frame.append(("floor", OUT, b))
                    continue
                if shape and b[4] > sketch.TOP + 3 and abs(mid[0]) < 15 and mid[1] < 12.3:
                    continue  # bloco do 3o andar: ja entrou como parede e telhado
            elif shape or big or mesh["size"] == [0.2, 0.5, 1.5] or min(mesh["size"]) >= 0.2 and room == "Escadaria do subsolo":
                if level == APART:
                    ceiling = shape == "floor" and b[1] > 2.4
                    frame.append(("ceil" if ceiling else shape or "wall", APART, [float(v) for v in (*(np.array(b[:3]) + move), *(np.array(b[3:]) + move))]))
                continue
            elif mesh["shape"] == "SphereMesh" or mesh["color"] in GLOW:
                continue  # ponto aceso, tela ou chapa de um objeto que ja entrou
            kind, name = loose_type(where, mesh, b, room)
            bins[where, kind, name, room if kind != "Fachada" else ""].append(mesh)
    for (where, kind, name, room), meshes in bins.items():
        for group in touch([sketch.bounds(m) for m in meshes]):
            add(kind, name, [of_mesh(meshes[i]) for i in group])
    for label in singles:
        host = min((o for o in out if o["s"]), key=lambda o: reach(o, label["at"]))
        if reach(host, label["at"]) < 0.1:  # etiqueta ou visor do proprio objeto
            host["d"] = " · ".join(filter(None, (host["d"], label["text"])))
            continue
        w, h = label["size"][0], label["size"][1]
        c, s = np.cos(label["yaw"]), np.sin(label["yaw"])
        columns = np.array([[w * c, 0, 0.02 * s], [0, h, 0], [-w * s, 0, 0.02 * c]])
        at, half = np.array(label["at"]), np.abs(columns).sum(1) / 2
        clock = re.fullmatch(r"\d\d:\d\d", label["text"])
        add("Relógio" if clock else "Placa e letreiro", ("Relógio digital " if clock else "") + " ".join(label["text"].split()),
            [[0, columns, at - columns.sum(1) / 2, [*(at - half), *(at + half)]]])
    for door in data["doors"]:
        (x, y, z), a = door["at"], door["yaw"]
        c, s = np.cos(a), np.sin(a)
        hinge = np.array([x - 0.75 * c, y, z + 0.75 * s])
        columns = np.array([[1.45 * s, 0, 0.06 * c], [0, 2.4, 0], [1.45 * c, 0, -0.06 * s]])
        corner = hinge - columns[:, 2] / 2
        ends = np.array([corner, corner + columns[:, 0], corner + columns.sum(1), corner + columns[:, 1] + columns[:, 2]])
        add("Porta", "Porta: " + door["label"], [[0, columns, corner, [*ends.min(0), *ends.max(0)]]], later=int(not door["visible"]))
    drawn = {o["n"] for o in out if o["s"]}
    for item in data["items"]:
        if item["prompt"] in drawn or item["id"] == "it_cabinet_note":
            continue
        at = np.array(item["at"], float)
        if item["visible"]:  # area de clique sobre um objeto que ja esta na lista
            host = min((o for o in out if not o["s"] and not o["a"] and TYPES[ORDER[o["t"]]][0] != "Rua"), key=lambda o: reach(o, at))
            assert reach(host, at) < 0.6, f"interacao sem objeto por perto: {item['id']}"
            host.update(s=1, d=item["prompt"])
            continue
        kind = next(k for k, ids in ITEMS.items() if re.fullmatch(ids, item["id"]))
        corner = at - [0.15, 0.03, 0.12]
        add(kind, item["prompt"], [[0, np.diag([0.3, 0.06, 0.24]), corner, [*corner, *(at + [0.15, 0.03, 0.12])]]], story=1, later=1)
    whole = sum(g[0] >= 3 for o in out for g in o["g"])
    assert whole == len(data["models"]), f"{len(data['models']) - whole} modelos do jogo ficaram fora da lista"
    out = list({(o["t"], *o["b"]): o for o in out}.values())  # a cadeira da CAM-05 existe duas vezes no mesmo lugar
    out.sort(key=lambda o: (o["l"], o["t"], o["s"], o["a"]))
    for o in out:  # codigo da edicao: muda quando a peca muda de lugar no jogo
        o["id"] = "|".join([ORDER[o["t"]], o["n"], o["r"], ",".join(f"{v:.2f}" for v in o["b"])])
    assert len({o["id"] for o in out}) == len(out), "codigo de objeto repetido"
    # Uma falta so entra na lista se a medicao concordar com ela; sala que ja ganhou o objeto sai.
    missing = []
    for q in LACK:
        q["at"] = next((r["r"] for r in known if (r["l"], r["n"]) == (q["l"], q["n"])), None)
        if not q["at"]:
            print(f"falta resolvida, fora da lista: {q['n']} (andar {q['l']}), a sala abriu")
            continue
        have = collections.Counter(ORDER[o["t"]] for o in out if (o["l"], o["r"]) == (q["l"], q["n"]))
        wrong = [t for t in q["zero"] + (FIXED if q["w"] == 2 else []) if have[t]] + [t for t in q["has"] if not have[t]]
        assert all(t in TYPES for t in q["zero"] + q["has"]), q["n"]
        if wrong or not q["w"] and sum(have[t] for t in FIXED):
            print(f"falta resolvida, fora da lista: {q['n']} (andar {q['l']}), mudou {', '.join(wrong) or 'ganhou movel'}")
            continue
        missing.append(q)
    lack = [{k: q[k] for k in ("l", "n", "w", "now", "add", "at")} for q in missing]
    return dict(shapes=shapes, objects=out, lack=lack, rooms=known, types=[[n, *TYPES[n]] for n in ORDER],
                frame=[sketch.box(kind, level, *b) for kind, level, b in frame])
