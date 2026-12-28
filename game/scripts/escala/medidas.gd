extends RefCounted
## Medidas do prédio na altura do personagem (olhos a 1,60 m, 1,72 m de altura).
##
## O cenário nasce na escala antiga e `cenario_editavel.tscn` encaixa as peças
## pela posição de nascimento. Por isso o código dos andares não muda: o ajuste
## roda uma vez, com o prédio já montado (ver escala.gd).

const TETO_ANTES := 3.0
const TETO := 2.70            # as janelas vão até 2,695: mais baixo que isso corta o vidro
const PORTA_ANTES := Vector2(1.5, 2.5)
const PORTA := Vector2(1.0, 2.1)   # folha; a maçaneta cai junto, de 1,27 para 1,07
const MESA_ANTES := 1.08
const MESA := 0.80            # mesa de sentar
const BALCAO := 0.90          # bancada de usar em pé: copa, almoxarifado, técnica
const CADEIRA := 0.92
