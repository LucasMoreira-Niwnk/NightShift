"""Texturas de desgaste do prédio, feitas por código a partir das fotos CC0 de
game/assets/textures/decay. Uso: python tools/texturas_abandono.py [folha.jpg]
Só grava o que ainda não existe: apague o PNG para refazer. Nos buracos e quebras o canal
alfa é a profundidade (0 = face da parede, 255 = 12 cm), lida por buraco.gdshader.
"""
import functools, pathlib, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes as tapa, gaussian_filter as borra, zoom

RAIZ = pathlib.Path(__file__).resolve().parent.parent / "game/assets/textures"
SAIDA = RAIZ / "abandono"
N = 512


def grade(n):
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    return x, y


def fbm(semente, base=4, oitavas=6, n=N, estica=(1, 1)):
    sorte = np.random.default_rng(semente)
    total, peso = np.zeros((n, n)), 1.0
    for o in range(oitavas):
        ky, kx = max(1, round(base * 2**o * estica[1])), max(1, round(base * 2**o * estica[0]))
        if max(kx, ky) + 2 > n: break
        ruido = sorte.random((ky + 4, kx + 4)) - 0.5
        total += peso * np.asarray(Image.fromarray(ruido.astype("f")).resize((n, n), Image.BICUBIC, (1, 1, kx + 1, ky + 1)))
        peso *= 0.55
    return total


def rampa(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


@functools.lru_cache
def foto(nome): return np.asarray(Image.open(RAIZ / f"decay/{nome}/diff.jpg").convert("RGB")).astype(float)


def salva(nome, cor, alfa):
    Image.fromarray(np.dstack([np.clip(cor, 0, 255), np.clip(alfa, 0, 1) * 255]).astype("uint8"), "RGBA").save(SAIDA / f"{nome}.png")


def beirada(x, y, s):  # some antes da borda, sem deixar corte reto
    return rampa(0.62, 0.97, np.maximum(abs(x), abs(y)) + fbm(s + 40, 5, 5, len(x)) * 0.30) * 1.6 + rampa(0.90, 0.98, np.maximum(abs(x), abs(y))) * 2


# [foto, semente, x, y do recorte, largura, altura, frequência, quanto cai]
REBOCOS = {
    4: ("damaged_plaster", 41, 160, 1530, 1.05, 0.70, 3, 0.52), 5: ("damaged_plaster", 52, 690, 1500, 0.80, 1.05, 4, 0.50),
    6: ("worn_mossy_plasterwall", 63, 100, 1000, 1.10, 0.80, 3, 0.50), 7: ("damaged_plaster", 349, 230, 860, 1.10, 0.62, 6, 0.40),
    8: ("damaged_plaster", 85, 1480, 860, 0.95, 0.95, 7, 0.30), 9: ("worn_mossy_plasterwall", 388, 1250, 300, 0.75, 1.00, 7, 0.36),
    10: ("damaged_plaster", 405, 100, 40, 0.85, 0.85, 6, 0.40),
}


def reboco(i):
    x, y = grade(N)
    nome, s, cx, cy, lx, ly, freq, cai = REBOCOS[i]
    f = fbm(s, freq) + cai - np.hypot(x / lx, y / ly) * 0.95 - beirada(x, y, s)
    f = np.where(tapa(f > 0), np.maximum(f, 0.09), f)  # ilha de tinta no meio vira olho de bicho
    m = rampa(0, 0.035, f)
    cor = foto(nome)[cy:cy + N, cx:cx + N] * (0.92 if nome == "damaged_plaster" else 0.80)
    sombra = np.clip(borra(m, 5) - borra(np.roll(m, (3, 3), (0, 1)), 5), 0, 1) * 3 + (1 - rampa(0, 0.09, f)) * 0.45 * m
    salva(f"reboco_{i}", cor * (1 - np.clip(sombra, 0, 0.6))[..., None], m)


# [semente, cor, frequência das colônias, forma]
MOFOS = {
    3: (33, (30, 33, 27), 16, "solto"), 4: (45, (40, 48, 30), 8, "nuvem"), 5: (53, (34, 36, 28), 12, "teto"),
    6: (64, (44, 42, 34), 15, "canto"), 7: (75, (36, 38, 28), 9, "escorre"), 8: (86, (58, 46, 30), 14, "escorre"),
    9: (97, (28, 32, 30), 22, "teto"),
}


def mofo(i):
    x, y = grade(N)
    s, cor, freq, forma = MOFOS[i]
    onda = fbm(s, 3)
    if forma == "teto": f = onda * 0.9 + 0.62 - (y + 1) * 0.62 - rampa(0.55, 1, abs(x))
    elif forma == "canto": f = onda * 0.9 + 0.75 - np.hypot(x + 0.9, y + 0.9) * 0.62
    elif forma == "escorre":
        f = fbm(s + 9, 7, 4, estica=(1.6, 0.12)) * 1.5 + 0.55 - (y + 1) * 0.45 - rampa(0.30, 0.95, abs(x) + fbm(s + 41, 6, 4, estica=(1, 0.3)) * 0.4) * 1.4
    else: f = onda + (0.72 if forma == "solto" else 0.60) - np.hypot(x, y) * 0.95
    corpo = rampa(-0.05, 0.65, f)
    corte = rampa(0.60, 0.30, corpo) * (0.38 if forma == "solto" else 0.30)
    estica = (1, 0.35) if forma == "escorre" else (1, 1)
    a = rampa(corte, corte + 0.22, fbm(s + 3, freq * 2, 4, estica=estica)) * 0.55 + rampa(corte, corte + 0.30, fbm(s + 4, freq, 4, estica=estica)) * 0.45
    a = borra(a, 0.7) * rampa(0, 0.4, corpo) * 0.8 + corpo * 0.24
    # Nenhuma mancha pode terminar reta na borda, a não ser no teto.
    a = np.clip(a, 0, 0.84) * rampa(1, 0.82, abs(x)) * rampa(1, 0.80, y)
    salva(f"mofo_{i}", np.array(cor) + fbm(s + 1, 8)[..., None] * 24, a)


# [semente, achatado, segundo centro, cor, anéis (raio, força)]
INFILTRACOES = {
    3: (37, (1.0, 0.72), None, (92, 66, 34), ((0.78, 0.55), (0.55, 0.22))),
    4: (48, (0.85, 0.85), (0.42, 0.30), (104, 82, 50), ((0.66, 0.42), (0.44, 0.40), (0.26, 0.30))),
    5: (59, (0.95, 0.95), None, (78, 54, 30), ((0.70, 0.30), (0.62, 0.42), (0.36, 0.20), (0.16, 0.50))),
    6: (61, (0.70, 1.0), (-0.36, -0.38), (98, 78, 52), ((0.72, 0.36), (0.40, 0.46))),
    7: (72, (0.92, 0.80), None, (86, 72, 48), ((0.80, 0.24), (0.58, 0.40), (0.50, 0.30))),
}


def infiltracao(i):
    x, y = grade(N)
    s, forma, outro, cor, aneis = INFILTRACOES[i]
    d = np.hypot(x / forma[0], y / forma[1])
    if outro: d = np.minimum(d * 1.25, np.hypot(x - outro[0], y - outro[1]) * 1.75)
    d = d + fbm(s, 3) * 0.42
    a = rampa(0.85, 0.2, d) * 0.22
    for raio, forca in aneis:
        a += np.exp(-((d - raio) / 0.028) ** 2) * forca + rampa(raio + 0.02, raio - 0.14, d) * rampa(raio - 0.3, raio, d) * forca * 0.4
    a *= 1 - rampa(0.84, 0.98, np.maximum(abs(x), abs(y)) + fbm(s + 40, 5, 5) * 0.12)
    salva(f"infiltracao_{i}", np.array(cor) + fbm(s + 2, 10)[..., None] * 30, np.clip(a, 0, 0.72))


TRINCAS = {1: (5, 0.04, 0.10, 0.75), 2: (16, 0.50, 0.03, 1.50), 3: (27, 0.96, 0.24, 2.60), 4: (38, 0.05, 0.80, -0.60)}


def trinca(i):
    """Rachadura: um caminho torto com galhos, mais larga no começo."""
    s, x0, y0, rumo = TRINCAS[i]
    sorte = np.random.default_rng(s)
    tinta = np.zeros((N, N))

    def risca(px, py, ang, largura, passos, galhos):
        base = ang
        for p in range(passos):
            ang += sorte.normal(0, 0.30) + (base - ang) * 0.05
            px += np.cos(ang) * 0.002; py += np.sin(ang) * 0.002
            if not (0.03 < px < 0.97 and 0.03 < py < 0.97): return
            raio = max(0.5, largura * (1 - p / passos) * N)
            cx, cy = int(px * N), int(py * N); k = int(raio) + 2
            yy, xx = np.mgrid[cy - k:cy + k + 1, cx - k:cx + k + 1]
            dentro = (yy >= 0) & (yy < N) & (xx >= 0) & (xx < N)
            forca = np.clip(raio + 0.5 - np.hypot(xx - px * N, yy - py * N), 0, 1)
            np.maximum.at(tinta, (yy[dentro], xx[dentro]), forca[dentro])
            if galhos and sorte.random() < 0.008: risca(px, py, ang + sorte.choice([-1, 1]) * sorte.uniform(0.4, 0.9), largura * 0.5, int(passos * sorte.uniform(0.12, 0.35)), galhos - 1)

    risca(x0, y0, rumo, 0.0045, 560, 1)
    a = np.maximum(tinta * 0.9, np.clip(borra(tinta, 4), 0, 1) * 0.5)
    salva(f"trinca_{i}", np.array([28, 26, 21]) + fbm(s + 2, 30, 3)[..., None] * 30, a)


# Tijolos inteiros na foto: x0, y0, x1, y1.
TIJOLOS = [(178, 1692, 312, 1770), (802, 1700, 932, 1774), (652, 1600, 780, 1674), (160, 1784, 325, 1864), (364, 1786, 500, 1858),
    (34, 1877, 158, 1956), (740, 1790, 925, 1864), (486, 1868, 690, 1948), (430, 1976, 562, 2044), (746, 1874, 868, 1944)]
FUNDO = 0.12  # metros
LADO = 1.30  # metros do quadrado inteiro
NB = 768


def tijolada(sorte, img):
    """Parede de tijolo: cor e profundidade (m), e quem é cada tijolo."""
    m = NB / LADO
    alto, largo, junta = 0.068 * m, 0.205 * m, 0.013 * m
    massa = zoom(img[1660:1700, 930:950], (NB / 40 * 0.25, NB / 20 * 0.25, 1), order=1)
    massa = np.tile(massa, (5, 5, 1))[:NB, :NB]
    massa = np.array([104, 82, 62]) + fbm(int(sorte.integers(999)), 40, 4, NB)[..., None] * 60 + (massa - massa.mean((0, 1))) * 0.5
    cor, fundo, dono = massa, 0.012 + fbm(int(sorte.integers(999)), 60, 3, NB) * 0.006, np.full((NB, NB), -1)
    lista, fila, y0 = [], 0, -sorte.uniform(0, alto)
    while y0 < NB:
        x0 = -(largo + junta) * (0.5 if fila % 2 else 0.0) - sorte.uniform(0, 8)
        while x0 < NB:
            a, b, c, e = int(max(x0, 0)), int(max(y0, 0)), int(min(x0 + largo, NB)), int(min(y0 + alto, NB))
            if c - a > 6 and e - b > 6:
                tx0, ty0, tx1, ty1 = TIJOLOS[sorte.integers(len(TIJOLOS))]
                peca = img[ty0:ty1, tx0:tx1][::sorte.choice([1, -1]), ::sorte.choice([1, -1])]
                peca = np.asarray(Image.fromarray(peca.astype("uint8")).resize((int(largo), int(alto)), Image.LANCZOS)).astype(float)
                sx, sy = int(a - x0), int(b - y0)
                peca = peca[sy:sy + e - b, sx:sx + c - a]
                e, c = b + peca.shape[0], a + peca.shape[1]
                yy, xx = np.mgrid[b:e, a:c]
                borda = np.minimum(np.minimum(xx - x0, x0 + largo - xx), np.minimum(yy - y0, y0 + alto - yy))
                forma = rampa(1.0, 4.5, borda + sorte.normal(0, 0.4, borda.shape))
                cor[b:e, a:c] = cor[b:e, a:c] * (1 - forma[..., None]) + peca * sorte.uniform(0.78, 1.06) * forma[..., None]
                fundo[b:e, a:c] = fundo[b:e, a:c] * (1 - forma) + (sorte.uniform(-0.002, 0.002) + 0.0012) * forma
                dono[b:e, a:c] = len(lista)
                lista.append(((x0 + largo / 2) / NB * 2 - 1, (y0 + alto / 2) / NB * 2 - 1))
            x0 += largo + junta
        y0 += alto + junta; fila += 1
    return cor, fundo, dono, lista


# [semente, largura e altura da queda, frequência, tijolos arrancados, centro deles, cano]
BURACOS = {
    1: (201, 0.62, 0.46, 3, 5, (0.05, 0.05), False), 2: (212, 0.46, 0.60, 4, 4, (-0.05, 0.10), False),
    3: (223, 0.70, 0.40, 3, 7, (0.10, 0.0), False), 4: (238, 0.44, 0.86, 3, 11, (0.0, 0.0), True),
    5: (245, 0.52, 0.52, 5, 3, (0.12, -0.10), False), 6: (256, 0.74, 0.55, 4, 8, (-0.15, 0.05), False),
}


def buraco(i):
    img = foto("damaged_plaster")
    x, y = grade(NB)
    s, lx, ly, freq, arranca, meio, cano = BURACOS[i]
    sorte = np.random.default_rng(s)
    cor, fundo, dono, lista = tijolada(sorte, img)
    forma = fbm(s, freq, 6, NB) * 0.75 + 0.62 - np.hypot(x / lx, y / ly) * 0.62 - beirada(x, y, s)
    m = LADO / 2  # unidade da forma em metros, aproximada
    # Reboco de 2,2 cm: a quina quebrada desce em rampa e mostra o miolo claro.
    desce = rampa(0.0, 0.055, forma + fbm(s + 5, 40, 3, NB) * 0.03)
    cal = np.array([150, 141, 124]) + fbm(s + 6, 50, 4, NB)[..., None] * 60
    quina = (1 - rampa(0.03, 0.075, forma))[..., None]
    cor = cor * (1 - quina) + cal * quina
    z = 0.022 * desce + fundo * desce
    # Tijolos que caíram: vai até o fundo, com resto de massa e borda lascada.
    ordem = sorted(range(len(lista)), key=lambda t: np.hypot((lista[t][0] - meio[0]) / (lx if not cano else 0.2), (lista[t][1] - meio[1]) / ly) + sorte.uniform(0, 0.12))
    vao = np.isin(dono, ordem[:arranca]).astype(float)
    vao = borra(vao, 7) + fbm(s + 7, 16, 5, NB) * 0.34
    dentro = rampa(0.42, 0.52, vao) * rampa(0.10, 0.20, forma)
    interior = np.array([66, 52, 41]) + fbm(s + 8, 18, 5, NB)[..., None] * 46
    cor = cor * (1 - dentro[..., None]) + interior * dentro[..., None]
    z = z * (1 - dentro) + (0.098 + fbm(s + 9, 10, 5, NB) * 0.022) * dentro
    # Barro novo na quebra do tijolo.
    quebra = (rampa(0.30, 0.42, vao) * (1 - rampa(0.46, 0.56, vao)) * rampa(0.10, 0.20, forma))[..., None]
    cor = cor * (1 - quebra * 0.6) + np.array([150, 82, 54]) * quebra * 0.6
    if cano:  # tubo de água de 32 mm, em pé, que alguém foi procurar
        d = abs(x + 0.02 + 0.01 * np.sin(y * 4)) * m / 0.016
        tubo = (d < 1) * (dentro > 0.35)
        z = np.where(tubo, np.minimum(z, 0.072 - np.sqrt(np.clip(1 - d * d, 0, 1)) * 0.016), z)
        ferro = np.array([92, 86, 78]) + fbm(s + 10, 14, 5, NB, (1, 0.4))[..., None] * np.array([90, 50, 30])
        cor = np.where(tubo[..., None], ferro, cor)
    # Luz que não chega: quanto mais fundo que a vizinhança, mais escuro.
    abafado = sum(np.clip(z - borra(z, r), 0, 1) * p for r, p in ((3, 14), (10, 10), (28, 8)))
    cor = cor * np.clip(1 - abafado, 0.30, 1)[..., None] * (1 - rampa(0.03, 0.10, z) * 0.30)[..., None]
    # Tinta que soltou em volta: casca rasa, já é buraco para o shader.
    solta = rampa(-0.045, -0.035, forma + fbm(s + 11, 14, 4, NB) * 0.10) * (1 - rampa(0, 0.02, forma))
    cor = np.where((solta > 0.5)[..., None], cal * 1.02, cor)
    z = np.maximum(np.where(forma > 0, np.maximum(z, 0.0016), 0), (solta > 0.5) * 0.0016)
    salva(f"buraco_{i}", cor, z / FUNDO)


# [semente, largura e altura do vão, placas soltas]
QUEBRAS = {1: (301, 0.60, 0.50, 6), 2: (318, 0.50, 0.58, 5), 3: (327, 0.62, 0.44, 8), 4: (344, 0.54, 0.54, 7)}


def quebra(i):
    """Asfalto do pátio estourado por mato: placas de quina viva, terra no fundo e
    um monte no meio que chega quase na face, de onde a planta sai."""
    x, y = grade(N)
    s, lx, ly, soltas = QUEBRAS[i]
    sorte = np.random.default_rng(s)
    # Placas tortas; as do meio saíram e a divisa das vizinhas vira rachadura.
    pontos = sorte.uniform(-1.1, 1.1, (110, 2))
    tx, ty = x + fbm(s, 9, 5) * 0.09, y + fbm(s + 1, 9, 5) * 0.09
    longe = np.hypot(tx[..., None] - pontos[:, 0], ty[..., None] - pontos[:, 1])
    dono = longe.argmin(2)
    ordem = np.sort(longe, 2)
    perto = np.hypot(pontos[:, 0] / lx, pontos[:, 1] / ly) + sorte.uniform(-0.12, 0.12, len(pontos))
    vao = borra((perto < 1.0)[dono].astype(float), 1.6) + fbm(s + 2, 30, 4) * 0.10
    dentro = rampa(0.38, 0.62, vao)
    raio = np.hypot(x, y)
    # A rachadura afina e some para fora.
    largo = 0.020 * (1 - rampa(0.55, 0.92, raio + fbm(s + 3, 4, 3) * 0.25))
    risco = (ordem[..., 1] - ordem[..., 0] < largo) & (dentro < 0.5)
    chao = foto("brown_mud_leaves_01")[i * 340:i * 340 + N, s:s + N]
    monte = 1 - rampa(0.04, 0.46, raio + fbm(s + 4, 5, 4) * 0.12)
    grao = fbm(s + 5, 34, 4)
    z = 0.052 - 0.044 * monte + grao * 0.010
    cor = chao * 0.72 * (0.85 + grao * 0.5)[..., None]
    # Pedaços de asfalto que ficaram soltos na terra.
    brita = 78 + fbm(s + 6, 90, 3) * 60
    for _ in range(soltas):
        a, r, t = sorte.uniform(0, 6.28), sorte.uniform(0.26, 0.40), sorte.uniform(0.035, 0.075)
        g = sorte.uniform(0, 6.28)
        dx, dy = x - np.cos(a) * r * lx / 0.55, y - np.sin(a) * r * ly / 0.55
        u, v = dx * np.cos(g) + dy * np.sin(g), dy * np.cos(g) - dx * np.sin(g)
        caco = np.maximum.reduce([abs(u) - t, abs(v) - t * 0.7, abs(u + v) - t * 1.25]) + fbm(s + 7, 20, 3) * 0.02 < 0
        z = np.where(caco, z - 0.016, z)
        cor = np.where(caco[..., None], (brita * 0.85)[..., None] * np.array([1, 1.01, 1.03]), cor)
    # Quina quebrada: a brita aparece mais clara na espessura do asfalto.
    quina = (rampa(0.30, 0.42, vao) * (1 - rampa(0.60, 0.95, vao)))[..., None]
    cor = cor * (1 - quina) + (brita * 1.08)[..., None] * quina
    z = np.clip(z, 0.006, 0.07) * dentro
    abafado = sum(np.clip(z - borra(z, r), 0, 1) * p for r, p in ((3, 14), (10, 10)))
    cor = cor * np.clip(1 - abafado, 0.35, 1)[..., None]
    cor = np.where(risco[..., None], np.array([24, 23, 21]), cor)
    z = np.where(risco, np.maximum(z, 0.008), z)
    # Nada encosta na beira do quadrado.
    z = np.where(np.maximum(abs(x), abs(y)) > 0.97, 0, np.where(z < 0.0015, 0, z))
    salva(f"quebra_{i}", cor, z / FUNDO)


def faz(tarefa): globals()[tarefa[0]](tarefa[1])


if __name__ == "__main__":
    tudo = {"reboco": REBOCOS, "mofo": MOFOS, "infiltracao": INFILTRACOES, "trinca": TRINCAS, "buraco": BURACOS, "quebra": QUEBRAS}
    faltam = [(f, i) for f, lista in tudo.items() for i in lista if not (SAIDA / f"{f}_{i}.png").exists()]
    with Pool(6) as equipe: equipe.map(faz, faltam, chunksize=1)
    print(len(faltam), "texturas feitas em", SAIDA)
    if len(sys.argv) > 1:
        todas = sorted(SAIDA.glob("*.png"), key=lambda p: (p.stem.split("_")[0], int(p.stem.split("_")[1])))
        colunas = 9
        folha = Image.new("RGB", (colunas * 220, -(-len(todas) // colunas) * 220), (142, 158, 134))
        for i, p in enumerate(todas):
            q = Image.open(p).resize((214, 214))
            if p.stem.startswith(("buraco", "quebra")): q.putalpha(q.getchannel("A").point(lambda v: 255 if v > 1 else 0))
            folha.paste(q, (i % colunas * 220, i // colunas * 220), q)
        folha.save(sys.argv[1], quality=90)
