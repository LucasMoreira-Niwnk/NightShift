# Desenha as tres plantas de parede com as medidas do jogo montado.
# Uso: tools/build_signage.ps1 (gera e transforma o texto em contorno).
import math, sys
root = sys.argv[1]
INK, DOOR, RED = '#263831', '#536e5d', '#a34230'

class Plan:
    def __init__(s, x0, y0, k, east_up):
        s.x0, s.y0, s.k, s.east_up, s.o = x0, y0, k, east_up, []
    def p(s, x, z):  # mundo -> desenho
        if s.east_up: return (s.x0 + (z + 24.3) * s.k, s.y0 + (8 - x) * s.k)
        return (s.x0 + (x + 14.4) * s.k, s.y0 + (z + 24.3) * s.k)
    def rect(s, x0, z0, x1, z1, fill, stroke=INK, w=5, extra=''):
        a, b = s.p(x0, z0), s.p(x1, z1)
        s.o.append(f'<rect x="{min(a[0],b[0]):.1f}" y="{min(a[1],b[1]):.1f}" width="{abs(b[0]-a[0]):.1f}" height="{abs(b[1]-a[1]):.1f}" fill="{fill}" stroke="{stroke}" stroke-width="{w}"{extra}/>')
    def line(s, pts, color, w, extra=''):
        d = ' '.join(('M' if i == 0 else 'L') + '%.1f,%.1f' % s.p(*q) for i, q in enumerate(pts))
        s.o.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}"{extra}/>')
    def arrow(s, pts, color, w, extra=''):
        s.line(pts, color, w, extra)
        a, b = s.p(*pts[-2]), s.p(*pts[-1])
        t = math.atan2(b[1]-a[1], b[0]-a[0])
        h = [(b[0]-12*math.cos(t+d), b[1]-12*math.sin(t+d)) for d in (0.55, -0.55)]
        s.o.append('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f" fill="none" stroke="%s" stroke-width="%s"/>' % (*h[0], *b, *h[1], color, w))
    # vão na parede (along = eixo da parede) + folha abrindo para o lado "into"
    def door(s, x, z, along, into, gap, color=DOOR, width=1.5):
        h = width / 2
        ax, az = (1, 0) if along == 'x' else (0, 1)
        a, b = (x - ax*h, z - az*h), (x + ax*h, z + az*h)
        s.line([a, b], gap, 8)
        nx, nz = (0, into) if along == 'x' else (into, 0)
        arc = [(a[0] + (ax*math.cos(t) + nx*math.sin(t))*width, a[1] + (az*math.cos(t) + nz*math.sin(t))*width) for t in [i*math.pi/16 for i in range(9)]]
        s.line([a, arc[-1]], color, 4)
        s.line(arc, color, 1.5)
    def text(s, x, y, size, t, anchor='middle', fill=None, turn=0):
        f = f' fill="{fill}"' if fill else ''
        r = f' transform="rotate({turn} {x:.1f} {y:.1f})"' if turn else ''
        s.o.append(f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" font-size="{size}"{f}{r}>{t}</text>')
    def label(s, x, z, size, lines, fill=None, turn=0):
        cx, cy = s.p(x, z)
        for i, t in enumerate(lines):
            d = (i - (len(lines)-1)/2) * size * 1.1 + size * 0.35
            s.text(cx + (d if turn else 0)*(1 if turn else 0), cy + (0 if turn else d), size, t, fill=fill, turn=turn)
    def dot(s, x, z, r, color):
        s.o.append('<circle cx="%.1f" cy="%.1f" r="%d" fill="%s" stroke="#fff3db" stroke-width="4"/>' % (*s.p(x, z), r, color))
    def save(s, name, w, h, bg, head=''):
        open(f'{root}/{name}.svg', 'w', encoding='utf-8', newline='\n').write(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n<rect width="{w}" height="{h}" fill="{bg}"/>\n{head}<g font-family="sans-serif" fill="{INK}">\n' + '\n'.join(s.o) + '\n</g></svg>\n')

def stair(s, x0, z0, x1, z1, along):
    s.rect(x0, z0, x1, z1, '#d5d6bf', w=2)
    n = 12
    for i in range(1, n):
        if along == 'z':
            z = z0 + (z1-z0)*i/n; s.line([(x0, z), (x1, z)], '#526657', 1.4)
        else:
            x = x0 + (x1-x0)*i/n; s.line([(x, z0), (x, z1)], '#526657', 1.4)

# ---------------- térreo ----------------
def ground(name, s, here, head, turn):
    s.rect(-14.4, -10.6, -8, 3.1, '#d9d2b4')                       # torre de serviço
    s.rect(-3, -24.3, 3, -15.8, '#d9d2b4')                         # torre da escada principal
    stair(s, -2.45, -22.5, -0.35, -18, 'z'); stair(s, 0.35, -22.5, 2.45, -18, 'z')
    s.arrow([(-1.4, -17.4), (-1.4, -23.3), (1.4, -23.3), (1.4, -18.6)], DOOR, 4)
    stair(s, -11.9, -0.05, -9, 2.05, 'x'); stair(s, -11.9, -10.05, -9, -7.95, 'x')
    s.arrow([(-8.6, 1), (-13, 1), (-13, -9), (-9.4, -9)], DOOR, 4)
    s.rect(-2, -15.8, 2, 4, '#e9e5d6')                             # corredor
    s.rect(-8, 4, 8, 12, '#d8d6c2')
    for r, color in [((-8,-2,-2,4), '#aebfb1'), ((-8,-6,-2,-2), '#cbc4a8'), ((-8,-14,-2,-6), '#bdc6c5'),
                     ((2,-2,8,4), '#d3cbb0'), ((2,-10,8,-2), '#c9c1aa'), ((2,-12.2,8,-10), '#cfd3c4')]:
        s.rect(*r, color)
    s.rect(2, -14.2, 8, -12.2, 'none', stroke=DOOR, w=2)           # recuo externo
    s.line([(-2, 4), (2, 4)], '#e9e5d6', 8)
    for z, c in [(1, '#aebfb1'), (-4, '#cbc4a8'), (-10, '#bdc6c5')]: s.door(-2, z, 'z', -1, c)
    for z, c in [(1, '#d3cbb0'), (-5, '#c9c1aa'), (-11.1, '#cfd3c4')]: s.door(2, z, 'z', 1, c)
    s.door(2, -13.4, 'z', 1, '#e8e1ca', '#2f7d4f', 1.3)
    s.door(0, -15.8, 'x', -1, '#d9d2b4')
    s.door(-8, 1, 'z', 1, '#aebfb1')
    s.door(-9.2, 3.1, 'x', -1, '#d9d2b4')
    s.door(0, 12, 'x', -1, '#d8d6c2')
    s.arrow([(2.5, -13.4), (7, -13.4)], '#2f7d4f', 5)
    s.dot(*here, 12, RED)
    head(s)

def room_labels(s, big, small, turn):
    s.label(0, 8, big, ['RECEPÇÃO'])
    s.label(0, -4, small, ['CORREDOR PRINCIPAL'], turn=turn)
    s.label(-5, 2.9, 21, ['SEGURANÇA'])
    s.label(-5, -2.75, 16, ['ALMOXARIFADO'])
    s.label(-5, -7.7, big, ['SALA', 'TÉCNICA'])
    s.label(5.3, 1, big, ['COPA'])
    s.label(5, -7.5, big, ['ARQUIVO'])
    s.label(5.7, -11.1, 16, ['SANITÁRIOS'])

FOOT = 'VESPER / ADMINISTRAÇÃO · REV. 11/2008 · NÃO ACESSAR O SUBSOLO'
FRAME = '<rect x="22" y="22" width="856" height="1256" fill="none" stroke="#3f514c" stroke-width="3"/>\n<rect x="22" y="22" width="856" height="92" fill="#243c36"/>\n'

def furniture(s, legend_y):
    s.text(450, 62, 30, 'EDIFÍCIO VESPER', fill='#eee7d1')
    s.text(450, 96, 28, 'PLANTA DO TÉRREO · ORIENTAÇÃO INTERNA', fill='#c6d1bd')
    s.o.append(f'<rect x="92" y="{legend_y}" width="716" height="118" fill="#dad5bf" stroke="#526159" stroke-width="2"/>')
    s.o.append(f'<circle cx="135" cy="{legend_y+31}" r="10" fill="{RED}"/>')
    s.text(165, legend_y+39, 24, 'VOCÊ ESTÁ AQUI', 'start')
    s.text(125, legend_y+73, 23, 'Segurança: primeiro acesso à esquerda no corredor.', 'start')
    s.text(125, legend_y+102, 23, 'Arquivo à direita · Técnica à esquerda, ao fundo.', 'start')
    s.text(450, 1262, 17, FOOT)

def north(s, x, y, left):
    if left:
        s.o.append(f'<path d="M{x+30},{y} L{x-30},{y} M{x-16},{y-11} L{x-30},{y} L{x-16},{y+11}" fill="none" stroke="{INK}" stroke-width="4"/>')
        s.text(x-48, y+9, 26, 'N')
    else:
        s.o.append(f'<path d="M{x},{y+30} L{x},{y-30} M{x-11},{y-16} L{x},{y-30} L{x+11},{y-16}" fill="none" stroke="{INK}" stroke-width="4"/>')
        s.text(x, y-40, 26, 'N')

# recepção: parede norte, quem lê olha para o norte -> norte em cima
s = Plan(130, 132, 26.5, False)
def head_r(s):
    furniture(s, 1120); north(s, 120, 200, False)
    room_labels(s, 28, 20, -90)
    cx, cy = s.p(-10.9, -4); s.text(cx, cy, 17, 'ESCADA DE SERVIÇO', turn=-90)
    x, y = s.p(3.5, -21); s.text(x, y, 20, 'ESCADA PRINCIPAL', 'start'); s.text(x, y+26, 17, 'ESCADA BLOQUEADA', 'start', RED); s.text(x, y+48, 17, 'SEM ACESSO', 'start', RED)
    x, y = s.p(8.4, -13.6); s.text(x, y, 18, 'SAÍDA DE', 'start', '#2f7d4f'); s.text(x, y+22, 18, 'EMERGÊNCIA', 'start', '#2f7d4f')
    x, y = s.p(-9.9, 4.2); s.text(x, y+8, 20, 'PÁTIO')
    x, y = s.p(0, 12.7); s.text(x, y+5, 20, 'ENTRADA')
ground('floor_plan_reception', s, (-4.8, 4.9), head_r, -90)
s.save('floor_plan_reception', 900, 1300, '#e8e1ca', FRAME)

# segurança: parede leste da sala, quem lê olha para o leste -> leste em cima, norte à esquerda
s = Plan(56, 330, 21.7, True)
def head_s(s):
    furniture(s, 1120); north(s, 760, 185, True)
    s.label(4, 8, 24, ['RECEPÇÃO'])
    s.label(0, -4, 20, ['CORREDOR PRINCIPAL'])
    s.label(-5, 1, 18, ['SEGURANÇA'])
    s.label(-5, -4, 16, ['ALMOXA-', 'RIFADO'])
    s.label(-5, -10, 24, ['SALA', 'TÉCNICA'])
    s.label(5.3, 1, 24, ['COPA'])
    s.label(5.3, -6, 24, ['ARQUIVO'])
    cx, cy = s.p(5.75, -11.1); s.text(cx+5, cy, 13, 'SANITÁRIOS', turn=-90)
    s.label(-10.9, -3.8, 18, ['ESCADA DE', 'SERVIÇO'])
    x, y = s.p(-3.8, -23.8); s.text(x, y+20, 20, 'ESCADA PRINCIPAL', 'start')
    s.text(x, y+46, 17, 'ESCADA BLOQUEADA', 'start', RED); s.text(x, y+68, 17, 'SEM ACESSO', 'start', RED)
    x, y = s.p(8, -13); s.text(x, y-38, 20, 'SAÍDA DE', fill='#2f7d4f'); s.text(x, y-14, 20, 'EMERGÊNCIA', fill='#2f7d4f')
    x, y = s.p(-9.2, 3.6); s.text(x+8, y+6, 18, 'PÁTIO', 'start')
    x, y = s.p(0, 12); s.text(x+24, y, 18, 'ENTRADA', turn=-90)
    s.text(450, 930, 22, 'Desenho orientado para quem lê nesta parede.')
ground('floor_plan_security', s, (-2.9, -0.76), head_s, 0)
s.save('floor_plan_security', 900, 1300, '#e8e1ca', FRAME)

# ---------------- 2º andar: parede leste do corredor -> leste em cima ----------------
s = Plan(56, 200, 28, True)
I2, RM = '#25453b', '#b4c1a2'
s.rect(-14.4, -10.6, -8, 3.1, '#b7ab86', I2, 4)
s.rect(-3, -24.3, 3, -14, '#bec7ad', I2, 4)
s.rect(-8, -14, 8, 10, '#84998b', I2, 4)
s.rect(-1.6, -14, 1.6, 10, '#c5cfb3', I2, 4)
for r in [(-8,-13,-1.6,-5), (-8,-3,-1.6,7), (-8,7,-1.6,10), (1.6,-14,8,-9), (1.6,-9,8,5), (1.6,5,8,10)]:
    s.rect(*r, RM, I2, 4)
stair(s, -2.45, -22.5, -0.35, -18, 'z'); stair(s, 0.35, -22.5, 2.45, -18, 'z')
s.arrow([(1.4, -16.6), (1.4, -23.3), (-1.4, -23.3), (-1.4, -17.6)], '#526657', 4)
stair(s, -11.9, -0.05, -9, 2.05, 'x'); stair(s, -11.9, -10.05, -9, -7.95, 'x')
s.door(0, -14, 'x', -1, '#c5cfb3', I2)
for z in (-9, 2, 8.5): s.door(-1.6, z, 'z', -1, RM, I2)
for z, w in ((-10.2, 1.5), (-2, 1.5), (7.5, 1.5)): s.door(1.6, z, 'z', 1, RM, I2, w)
s.door(-8, -9, 'z', -1, '#b7ab86', I2)
s.door(-1.6, -4, 'z', -1, '#84998b', I2)       # porta fechada do corredor
s.door(-4.8, -5, 'x', 1, '#84998b', I2)        # porta com janela da administração
for z in (-6.8, -3.6, -0.4, 2.5): s.line([(8, z-0.8), (8, z+0.8)], '#43867c', 8)
for x in (-5.7, 5.7): s.line([(x-0.9, 10), (x+0.9, 10)], '#43867c', 8)
s.arrow([(0.6, -12.2), (0.6, -9), (-8, -9), (-13, -9), (-13, 1), (-9.3, 1)], '#a23e30', 7, ' stroke-dasharray="12 6"')
s.dot(1.0, -12.2, 11, '#246d8a')
for x, z, n in [(-4.8,-11,'1'), (-5,3,'2'), (4.8,-2.6,'3'), (-4.8,8.5,'4'), (4.8,-11.5,'5'), (4.8,7.5,'6')]:
    s.label(x, z, 40, [n])
cx, cy = s.p(-6.8, -4); s.text(cx, cy+6, 17, 'DEP.')
cx, cy = s.p(0, -15.9); s.text(cx+7, cy, 20, 'ESCADA', fill=I2, turn=-90)
s.label(-11, -3.8, 20, ['SERVIÇO'])
x, y = s.p(-14.4, -3.75); s.text(x, y+30, 20, 'DESCE ATÉ A SEGURANÇA', fill='#a23e30')
s.text(52, 72, 36, 'VESPER / PLANTA DE EMERGÊNCIA', 'start')
s.text(52, 110, 24, '02 — ADMINISTRAÇÃO / TI / REUNIÕES', 'start')
north(s, 1000, 150, True)
for i, t in enumerate(['1  ADMINISTRAÇÃO', '2  SALA DE TI', '3  REUNIÕES', '4  GERÊNCIA', '5  SANITÁRIOS', '6  PESSOAL']):
    s.text(52 + (i//3)*270, 915 + (i%3)*34, 24, t, 'start')
s.text(620, 915, 26, 'ROTA DE SAÍDA', 'start', '#a23e30')
for i, t in enumerate(['Pela administração e', 'escada de serviço.', 'Desça até a segurança.']):
    s.text(620, 947 + i*27, 21, t, 'start')
s.o.append('<circle cx="62" cy="1023" r="10" fill="#246d8a"/>')
s.text(84, 1031, 24, 'VOCÊ ESTÁ AQUI', 'start')
s.text(550, 1063, 18, 'DOIS LANCES + PATAMAR · PISOS SOBREPOSTOS / TÉRREO ABAIXO')
s.save('second_floor', 1100, 1100, '#e1dfcc', '<rect x="22" y="22" width="1056" height="1056" rx="8" fill="none" stroke="#25453b" stroke-width="3"/>\n')
