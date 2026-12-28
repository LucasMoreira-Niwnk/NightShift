# Personagens: personalidade, imagens e modelos 3D

Sete pessoas com corpo 3D, esqueleto e movimentos, prontas para entrar no jogo. **Ainda não foram colocadas nele.** **Tem spoiler.**

O que é da história vem de `docs/narrative/LORE.md`. O que está marcado com **(proposta)** foi criado aqui e ainda depende do aval do autor. Aparência, roupa e cabelo são todos proposta.

O lado engraçado de cada um e a ficha de voz estão em [CARISMA_E_VOZES.md](CARISMA_E_VOZES.md).

## Quem é quem

### Daniel Reis, 29 — operador temporário (o jogador)
- **É:** direto e cético. Pergunta antes de aceitar. Pegou o turno pelo dinheiro.
- **(proposta)** Faz piada seca quando está com medo. Não gosta de dever favor a ninguém.
- **Medo:** não ser ele mesmo.
- **No corpo:** ombros tensos, olha duas vezes para a mesma porta. A cópia faz tudo igual, só que sem hesitar.
- **Visual:** orelhudo, olhar caído, bochecha funda e barba por fazer; uniforme azul-escuro de 2008 com crachá.

### Henrique Almeida — segurança patrimonial, matrícula 017
- **É:** observador e teimoso. Desconfia de ordem automática, repara no que não bate e deixa pistas para quem vier depois.
- **(proposta)** 52 anos, muitos deles no prédio. Fala pouco e anota tudo à mão.
- **Medo:** ser repetido e ninguém perceber.
- **No corpo:** quase não se mexe; quando olha para a câmera, é de propósito.
- **Visual:** queixo largo, nariz grande e torto, uma sobrancelha sempre desconfiada; grisalho, bigode, uniforme azul-claro de 2006 com gravata.

### Helena Duarte — digita sempre a mesma linha
- **(proposta)** 58 anos, a mais antiga do escritório. Exigente, corrige o erro dos outros em silêncio.
- **No corpo:** coluna reta, só os dedos se mexem. Para um segundo antes de recomeçar a linha.
- **Visual:** rosto fino, nariz pontudo, queixo comprido e sobrancelha arqueada; coque grisalho, óculos gatinho vinho, brinco de pérola, blazer cinza.

### Marcos Vidal — arquiva sempre a mesma pasta
- **(proposta)** 47 anos, gentil e acomodado. Evita briga; percebeu algo errado e não contou.
- **No corpo:** curvado, confere a etiqueta mesmo já sabendo o que está escrito.
- **Visual:** quase sem queixo, papada, bochecha cheia e nariz de bola; calvo, óculos redondo na ponta do nariz para espiar por cima, camisa creme e gravata vermelha.

### Clara Nunes — ao telefone, sem falar
- **(proposta)** 26 anos, a mais nova. Comunicativa e curiosa: por isso o silêncio dela incomoda tanto.
- **No corpo:** cabeça inclinada, como quem espera a resposta do outro lado.
- **Visual:** olhos bem abertos, boca grande e nariz curto; cabelo cacheado preso no alto, argolas douradas, piercing no nariz, cardigã mostarda.

### Rafael Costa — na sala de reuniões
- **(proposta)** 34 anos, ambicioso. Defendia o projeto e fala por cima dos outros.
- **No corpo:** inclinado para a frente, mãos abertas na mesa, congelado no meio de um argumento.
- **Visual:** queixo e maçãs marcados, sobrancelha erguida; barba cheia, alargador, colete verde, manga dobrada e uma coroa pequena tatuada no antebraço esquerdo.

### Elisa Prado — na sala de reuniões
- **(proposta)** 36 anos, analítica. Era quem fazia a pergunta que ninguém queria responder.
- **No corpo:** imóvel, olhando para Rafael, e não para a mesa.
- **Visual:** pálpebra a meio, sobrancelha reta, boca e queixo pequenos; cabelo preto curto com franja, óculos retangular preto, sem brinco, gola alta vinho.

### Só voz, sem corpo (a história pede assim)
- **Augusto Ferraz:** calmo e educado demais. Nunca se apressa, e é isso que entrega que não é ele.
- **Dra. Lívia Sandoval:** racional. Justifica tudo, até o que a assusta.
- **MÍMESIS:** não é mau. Quer que ninguém desapareça e não entende por que isso assusta.

## Quem tem forma 3D

| Quem | 3D | Rosto |
|---|---|---|
| Daniel, Henrique | sim | completo: 18 formas para boca, lábios, bochechas, sobrancelhas e pálpebras |
| Helena, Marcos, Clara, Rafael, Elisa | sim | básico: pisca, mexe os olhos e abre a boca |
| Novo funcionário, figura da CAM-00, duplo e cópias | usam o corpo do Daniel | — |
| Augusto, Dra. Lívia, MÍMESIS | não: a história pede só voz | — |

## Os arquivos

| Pasta | O que tem |
|---|---|
| `modelos/completos/` | os 7 personagens inteiros, com esqueleto e movimentos |
| `modelos/cabecas/` | as 7 cabeças sozinhas, com pescoço |
| `modelos/corpos_sem_cabeca/` | 8 roupas, em corpo `masc` e `fem` |
| `completos/`, `cabecas/`, `corpos_sem_cabeca/` | as mesmas peças em imagem, quatro vistas |

`visao_geral.png` e `exemplos_de_mistura.png` são só para olhar.

**Os modelos (`.glb`)** têm 55 ossos com os nomes do humanoide do Godot (dedos, mandíbula e olhos inclusos) e entre 48 e 57 mil triângulos. Óculos, brincos e piercing são uma peça à parte, `Acessorios`, que pode ser escondida.

**Movimentos:** `parado-loop`, `sentado-loop`, `andar-loop`, `virar_cabeca`, `digitar-loop`, `telefone-loop`, `pegar`, `bater_no_vidro-loop`, `falar-loop` e `teste_movimentos` (passa por todas as juntas).

**Cuidados na mistura**
- Todas as peças usam o mesmo esqueleto e a mesma medida: cabeça e corpo já se encaixam no pescoço.
- O pescoço tem uma largura por tipo: Daniel, Henrique, Marcos e Rafael usam `masc`; Helena, Clara e Elisa usam `fem`.
- As mãos dos corpos sem cabeça têm um tom só. A cor da pele precisa ser ajustada para a da cabeça.
- Os corpos sem cabeça não têm a barriga do Marcos nem o porte do Henrique; para eles, prefira o `completos/`.

## História um pouco diferente por jogador

Sem mexer no roteiro, só pode variar quem **não tem nome**: operadores de sessões antigas ou descartadas e gente de passagem nas gravações. Um número sorteado no começo do jogo salvo escolhe cabeça, roupa e um detalhe (um bilhete, um hábito). Daniel, Henrique e os cinco da reunião ficam sempre iguais, porque a história depende de reconhecer o rosto deles. O novo funcionário continua sem mostrar o rosto; nele só a roupa ou o porte poderiam mudar.

## Refazer

Cores, rostos (`feicao`, em milímetros ou proporção) e acessórios (`acess`) ficam em `tools/personagens/gente.json`. Depois:

- Imagens: `./tools/personagens/desenha.ps1 -Godot <Godot 4.0 console>`
- Modelos: `./tools/personagens/gera_3d.ps1 -Godot <Godot 4.0 console>` (com `-Pessoa daniel` faz só um)
