# Registro de passagem entre agentes

Entradas mais recentes no topo. Cada uma diz o que mudou, por quê, o que foi validado de fato e o que fica para o próximo agente (Codex, Claude ou Lucas).

---

## 2026-12-29 — Claude — tela de carregamento "NIGHTSHIFT" e menu só com chuva (Godot 4.0)

- Pedido do Rhuan: tela de carregamento ao abrir, menu só com a chuva (sem o carro) e um carregamento mudo entre o menu e o jogo, porque travava logo depois de nascer.
- **Causa da travada**: o prédio se reorganizava (camadas, materiais iguais, sombras, luz assada) nos quadros 30, 120, 300 e 600. Cada vez custava uns 1,9 s, e as duas últimas caíam com o jogador já no controle.
- `scenes/abertura.tscn` é a cena inicial (`abertura.gd`). Ela mostra `carregamento.gd`, monta o prédio atrás da tela e faz a reorganização toda ali. Testes e ferramentas (`--smoke-test` etc.) seguem direto para `main.tscn`. "Menu principal" e "Jogar novamente" também passam por ela (`game.recomecar`).
- Depois de escolher jogar: `aquecer()` pausa o jogo, deixa tudo mudo e passa uma câmera por todas as portas para a placa preparar os materiais; só devolve o controle quando os quadros assentam (mínimo 2,5 s).
- Som do carro: saiu do menu e toca ao começar um turno novo (`soundscape.chegada`). No menu, os canais de música e efeitos ficam mudos (`so_chuva`), sem mexer no volume salvo.
- Medido na RTX 4060, quadros acima de 100 ms depois do controle: antes 1 (1,8 s), agora nenhum. Do menu escolhido até o controle: cerca de 6 s.
- **A abertura em si segue longa** (cerca de 30 s até o menu): é o tempo de montar o prédio, que já existia e agora fica atrás da tela. Não foi otimizada.
- Validado: malhas (camada, material, alcance, sombra) idênticas às da reorganização antiga, 10.163 malhas sem diferença; teste novo em `soundscape_tests.gd`; suíte completa na branch principal e na `predio-aprende`, sem falha; atalho de capítulo, "Continuar" e recomeço conferidos à parte.
- Não validado: som ouvido de verdade e a tela no monitor (tudo rodou escondido e sem áudio).

---

## 2026-12-29 — Claude — tensão invisível, sustos variados e pergunta sobre o pico de frametime

**Pedido (Rhuan):** ligar o sistema de desconforto à história, corrigir quatro problemas dos sustos (truque repetido, legenda que entrega, falta de alarme falso, trechos parados) e perguntar ao iniciar se o jogador quer o pico de frametime. Feito na 4.0 e na 4.7.

- `tensao.gd` (novo, `game.tensao`): nível de 0 a 1, sem barra e sem punição. Sobe no escuro, com o vulto à vista, encarando os monitores, a cada susto (inclui atender o 000) e devagar nos trechos parados (etapas 12, 20, 21, 31, 32). Desce na luz, mais rápido na segurança, e ao mudar de etapa. Não é salvo: carregar recomeça calmo.
- Efeitos: som grave (`infrasound.wav`) e zumbido das lâmpadas (`soundscape.gd`); acima da metade, desvio de cor lento (`discomfort.gd`). O rastro da câmera acompanha a tensão.
- Trechos parados: com tensão alta, até dois sons distantes ou alarmes falsos por etapa, com 60 s entre eles. A contagem recomeça ao carregar.
- História: depois do envelope 020, "DESCONFORTO DO OPERADOR: N%"; aparece de novo na autorização do cap. 4. Depois do reflexo do cap. 5 vai a 0% e música, zumbido e grave somem.
- Sustos: o vulto do vidro surge em silêncio e bate uma vez no escuro; no corredor repetido as lâmpadas apagam uma a uma até o jogador. Legendas de vidro, corredor, CAM-00, cadeira, ocupante, perfis e reflexo chegam depois da imagem.
- Menu: pergunta única "MAIS DESCONFORTO?" (Esc = sem o pico). O pico saiu dos níveis Leve/Médio/Intenso e só age com tensão acima da metade. As opções de desconforto agora são salvas; os controles finos do painel, não.
- Textos novos nos sete idiomas, sem revisão de falante nativo.

**Validado:** suítes completas nas duas versões, saída 0, com `tensao_tests.gd` novo e o corredor repetido até a luz voltar. Fotos da pergunta (nas duas) e do desvio de cor (4.7).
**Não validado:** ninguém jogou nem ouviu; volumes, ritmo e tempos das legendas precisam de ouvido. O pico em si não foi sentido em jogo.

---

## 2026-12-29 — Claude — luz assada em todo o mapa, qualidades reorganizadas e automático com meta de 60 FPS

**Pedido (Rhuan):** assar as salas que faltavam; Alto com luz e sombra em tempo real ("Traçado de raios"), do Padrão para baixo assada; "anime" vira "Shaders"; automático segurando 1080p a 60 FPS num PC com cerca de 30% do dele; merge e envio.

**Luz assada:** onze mapas em alta em `game/scenes/bake/`: os seis do prédio (térreo, 2º, 3º, escadas, rua, subsolo) e as cinco salas da história (simulação, transmissões, sala branca, corredor repetido, recepção reproduzida).
- O Godot 4.0 não abre o `.lmbake` da 4.7 e cai ao gravar o dele: o índice vai em `<parte>.tres`, que tem prioridade; os três `.lmbake` antigos ficaram sem uso. Para gerar: ler o `.lmbake` na 4.7 **com renderização** (em `--headless` as sondas voltam vazias) e escrever o texto. 14 peças de 7216 não casam e ficam em tempo real. O bake é feito na versão 4.7 do projeto.
- Com a rua assada, a lua só aparece no céu e não ilumina. Paredes sem relevo fino. As duas são decisões do Rhuan.
- `baked_light.gd`: quando a história apaga qualquer lâmpada de uma parte (blecaute, sustos, teste da CAM-00, Final A), o mapa daquela parte some e ela volta ao tempo real até tudo reacender.

- `recording_player.gd`: as gravações do computador usam uma cópia do prédio que o mapa não alcança (sem luz, e 62 mil erros na 4.0). A cópia agora é iluminada em tempo real; teste em `video_settings_tests.gd`.

**Qualidades** (`game_settings.gd`), todas em 1080p cheio:

| | Luz e sombra | High Texture | Shaders |
|---|---|---|---|
| Alto | tempo real ("Traçado de raios") | sim | sim |
| Padrão | assada + real em lanterna, personagens, portas e objetos | sim | sim |
| Médio | assada | sim | não |
| Baixo | assada | não | não |

- "Traçado de raios" é só o nome no menu: a sombra é a comum do Godot, não ray tracing.
- Automático (`DEGRAUS`): nota da placa 1,2 Alto; 0,34 Padrão; 0,30 Médio; 0,17 Baixo; abaixo disso, Baixo com escala 75% e 60%. A máquina de referência (1,0) fica no Padrão. Quem já usava o automático é medido de novo.

**Medido** (só na 4.7, 1080p, Médio/Padrão/Alto na mesma sessão, com a RTX 4060 Laptop presa em 600 MHz, nota 0,25): na rua, o ponto mais pesado, Alto 39 FPS, Padrão 46, Médio 55 a 56, Baixo 82. Com nota 0,30 a conta dá 60 no Médio; é conta, não medida.

**Validado:** fotos das cinco salas nas duas versões, no Alto e no Médio; apagar e reacender a simulação, o 2º andar e o prédio todo. Suítes completas nas duas versões: 16 grupos passam em cada uma. As da história rodam com o mapa aplicado.
**Não validado:** a partida inteira jogada com a luz assada; FPS e memória na 4.0; um PC fraco de verdade.
**Em aberto:** segundo mapa com o prédio apagado, luz nas portas, lâmpadas que piscam fora do corredor.

---
## 2026-12-28 — Claude — qualidade automática, escala de resolução em pixels, lua no céu e High Texture mais escuro

**Estado:** branch `feat/video-automatico`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão.

- **Automático** (Configurações > Vídeo): na primeira abertura mede a placa de vídeo e o processador (`desempenho.gd`, novo) e escolhe. 100% = o PC do usuário (RTX 4060 Laptop, Ryzen 9 7845HX). Só mede de novo se a placa ou o processador mudar, ou se a pessoa clicar em Automático.
  - Placa de 70% para cima: Padrão com High Texture e filtro anime. De 50% a 70%: Padrão só com High Texture. De 33% a 50%: Padrão puro. Abaixo de 33%: Médio. Abaixo de 15%: Baixo. Só o corte de 15% é proposta do Claude; os outros são do usuário.
  - Processador abaixo de 50%: objetos pequenos somem além de 6 m, folga da luz de 20° e High Texture e anime desligados. O corte de 50% também é proposta.
  - Luz assada: nunca, a pedido do usuário.
- **Escolha à mão vence:** mexer em qualidade, escala, High Texture, filtro ou Avançado desliga o automático (`Settings.manual`). Preferência salva antes desta versão fica como estava.
- **Alto** usa os valores do print do usuário e já liga High Texture e anime; as outras qualidades desligam os dois (`Settings.escolha`), e a pessoa religa se quiser. Na 4.0 a sombra tem um ajuste só, então lâmpadas e lua ficam em 4096; na 4.7 a lua fica em 512, como no print.
- **Lua no céu** (`lua.gd` e `lua.gdshader`, novos): a luz da lua já existia, mas o céu era só uma cor. A lua fica na direção dessa luz, fora de `world`, em qualquer qualidade. Se girar a luz, ela vai junto.
- **High Texture mais escuro**, a pedido do usuário: a curva de cor em `screen_filters.gd` não levanta mais o preto. A claridade média ficou perto da do Padrão nas fotos (4.7: céu 0,095 contra 0,116; arquivo 0,092 contra 0,104. 4.0: céu 0,050 contra 0,042; arquivo 0,117 contra 0,091). Com anime fica mais escuro que o Padrão, ainda legível.
- **Escala de resolução** saiu do Avançado para a tela de vídeo e mostra "95% — 1216 x 684", acompanhando a barra e o tamanho da janela.

**Por que esses alcances:** medido escondido, por lugar. Objetos pequenos a 6 m em vez de 9 m: na 4.0, de 13,5 mil para 10 mil desenhos na rua; na 4.7, de 2 a 12% a menos. Folga da luz em 20°: na 4.0, de 4,8 mil para 2,8 mil desenhos na recepção; na 4.7 quase não muda.

**Limites:** a placa é medida só em conta, sem memória de vídeo nem o tamanho do monitor; o processador, num núcleo só. Sem Vulkan, fica no Padrão puro. Para calibrar, `PLACA_MS` e `PROCESSADOR_MS`; o log mostra `QUALIDADE_AUTO`.

**Validado nas duas versões:** suíte completa com código 0 e 16 `_TEST_OK`; primeira abertura real com perfil isolado (escolheu High Texture e anime) e segunda abertura sem medir de novo; fotos escondidas em português, alemão e russo (4.0) e português, alemão e japonês (4.7), sem texto cortado.

**Fotos da lua:** escondidas, no Padrão e no Alto, nas duas versões. Teste novo em `architecture_tests.gd`: direção igual à da luz e nada na frente vista do pátio.

**Não validado:** peso do Alto novo; computador mais fraco de verdade (os casos fracos são testados por número) e partida jogada por uma pessoa.

---

## 2026-12-28 — Claude — mato em quebra do asfalto e árvore em canteiro

**Estado:** branch `feat/canteiros`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão.

- **`canteiros.gd`** (novo, chamado por `main.gd` depois da escala): acha as plantas da área externa na cena montada. Cada mato (40 no pátio, na rua e no pé das paredes) sai de uma quebra no asfalto com terra; cada uma das 8 árvores, de um canteiro de 1,5 m com guia de concreto de 13 cm e terra. Planta nova ganha a sua sem mexer no código. As floreiras da entrada ficaram como estavam.
- **Quebra:** o mesmo truque dos buracos de parede (`kit.gd`, `buraco`, com a família nova `quebra`). Quatro modelos, `quebra_1` a `quebra_4`, feitos por `tools/texturas_abandono.py`.
- O mato desceu de 1 a 4 cm para encostar na terra (antes flutuava sobre o asfalto). Nada mudou de lugar nos `.tscn`.
- `rua.gd`: o concreto da guia virou `concreto()`, para o canteiro usar o mesmo.
- `ui_capture.gd` fotografa também `canteiro` e `mato-no-asfalto`.

**Teste novo:** `canteiros`, em `architecture_tests.gd`: uma quebra por mato, sem sobrepor; planta encostada na terra; canteiro longe de carro, parede e grade; o jogador para na guia, consegue recuar e passa entre o canteiro e a grade.

**Validado nas duas versões:** suíte completa com código 0 e 16 `_TEST_OK`; fotos escondidas de perto e da altura do jogador, antes e depois (o antes de perto só no 4.7).

**Peso:** no 4.7, sem diferença na placa de vídeo (cerca de 1,4 ms com e sem). No 4.0 a medida escondida variou demais para concluir.

**Cuidado:** ao rodar a suíte por fora de `tools/godot.ps1`, inclua `--disable-render-loop`. Sem isso o jogo escondido anda a uns 2 quadros por segundo e os testes de porta falham sem motivo.

**Não validado:** partida jogada por uma pessoa. O mapa 3D (`docs/mapa/mapa.html`) não foi gerado de novo e não mostra os canteiros.

---

## 2026-12-28 — Claude — falas traduzidas nos sete idiomas

**Estado:** branch `feat/idiomas`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão.

- As 130 falas que estão no jogo hoje foram traduzidas, a pedido do usuário. As gravações novas de `docs/personagens/GRAVACOES.md` ficaram de fora: não estão aprovadas. Nenhuma fala em português mudou.
- **Mudou uma fala?** Troque o `msgid` e a tradução nos sete `.po`. `idioma_tests.gd` agora cobra as falas e confere se a legenda ainda reconhece quem fala (`Nome: `). `falas.pot` saiu.
- Diálogos montados em nome + fala usam `late.line()`, que põe as aspas de cada idioma.
- `ui_capture.gd` fotografa também a legenda e a ligação do capítulo 2.
- **Limite:** no registro do turno, os diálogos dos capítulos 3 a 5 ficam no idioma em que foram ouvidos; trocar o idioma depois não muda os antigos.

**Testes (nas duas versões):** suíte completa com código 0 e 16 `_TEST_OK` (`IDIOMA_TEST_OK`: 1.369 textos no 4.0 e 1.371 no 4.7, com as 130 falas). Fotos escondidas da legenda e da ligação nos sete idiomas no 4.0; no 4.7, em alemão, russo e chinês, sem aviso de texto cortado (só a legenda em alemão foi vista a olho).

**Não validado:** revisão por falante nativo (a tradução é de IA) e partida jogada por uma pessoa em outro idioma. As vozes não foram tocadas.

---

## 2026-12-28 — Claude — jogo em oito idiomas

**Estado:** branch `feat/idiomas`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão.

- **Idiomas:** português (padrão), inglês, chinês simplificado, russo, espanhol da América Latina, japonês, coreano e alemão, em interface, objetivos, tablet, terminal, bolsa, placas e documentos. Troca em Configurações > Idioma / Language, na hora, e fica guardada.
- **A tradução foi feita por IA e precisa da revisão de falantes nativos.**
- **Como funciona:** tradução nativa do Godot. A frase em português é a chave (`game/locale/*.po`); código, testes e checkpoint continuam em português. `idioma.gd` tem a lista de idiomas e a tradução linha por linha. Como mexer: [TRADUCAO.md](TRADUCAO.md).
- **Falas ainda em português**, de propósito: estão em `game/locale/falas.pot`, para quando o texto delas fechar.
- Frase nova no código precisa entrar em todos os `.po`: `idioma_tests.gd`, na suíte, acusa a que faltar, o encaixe trocado e o número que sumiu.
- `ui_capture.gd` aceita `--idioma=de,ru`, ganhou terminal, disjuntores e telas dos capítulos 3 a 5, e avisa texto que não cabe e placa larga demais.

**Falta:** fonte livre para chinês, japonês, coreano e russo (hoje vale a do Windows do jogador; baixar depende do usuário) e as palavras desenhadas nas plantas da parede (`assets/signage`, são imagens).

**Testes (nas duas versões):** suíte completa com código 0 e 16 `_TEST_OK`, com o novo `IDIOMA_TEST_OK` (1.241 textos no 4.0 e 1.243 no 4.7, em 7 idiomas, 130 falas pendentes). Fotos escondidas nos sete idiomas no 4.0 e em alemão, russo e chinês no 4.7, sem texto cortado. Em português, as telas comparadas com as de antes no 4.0 são iguais, fora o botão novo e 1 pixel no rodapé.

**Não validado:** partida jogada por uma pessoa em outro idioma; revisão por falante nativo; computador sem as fontes asiáticas do Windows.

---

## 2026-12-28 — Claude — personagens: personalidade, carisma e modelos 3D

**Estado:** branch `feat/historia`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão. Jogo e roteiro não mudaram: **nenhum modelo foi colocado no jogo ainda**.

- [personagens/README.md](personagens/README.md): personalidade, lista de quem tem 3D e como usar. O que não vem da bíblia está marcado como proposta.
- [personagens/CARISMA_E_VOZES.md](personagens/CARISMA_E_VOZES.md): lado cômico de cada um (aprovado pelo usuário), com regras para não atrapalhar o terror, e a ficha de voz. Só a voz do MÍMESIS foi aprovada; falta conferir se a Microsoft permite distribuí-la.
- `docs/personagens/modelos/`: 30 `.glb` feitos no projeto, sem material de fora: 7 personagens, 7 cabeças e 8 roupas em dois corpos. 55 ossos com nomes do humanoide do Godot, 10 movimentos nos completos. Daniel e Henrique têm rosto completo (18 formas); os outros piscam, mexem os olhos e abrem a boca.
- Cada rosto segue o carisma. Óculos, brincos e piercing ficam na peça `Acessorios`; Rafael tem manga dobrada e tatuagem no braço esquerdo.
- [TRADUCAO.md](TRADUCAO.md): pesquisa de países e idiomas e o que falta para traduzir.
- `docs/personagens/`: as mesmas peças em 120 imagens. `tools/personagens/`: `desenha.ps1` (imagens) e `gera_3d.ps1` (modelos).

**Testes:** os 30 modelos abertos escondidos no Godot 4.0 e no 4.7, sem erro, com fotos de cada pessoa em pose, piscando e de boca aberta. Depois disso só a pintura das narinas mudou, conferida no 4.0. `gera_3d.ps1` rodado com uma pessoa. **Não validado:** modelos dentro do jogo, custo de vários ao mesmo tempo e encaixe das mãos em teclado, telefone e vidro reais.

---

## 2026-12-28 — Claude — estudo do que a história precisa

**Estado:** branch `feat/historia`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão. Só documento: jogo e roteiro não mudaram.

- Lista por prioridade em [HISTORIA_O_QUE_FALTA.md](HISTORIA_O_QUE_FALTA.md): personagens, vozes, animações, objetos, efeitos e sons, mais quatro contradições que esperam decisão do autor (a principal é a data da reunião do capítulo 2).

**Base:** leitura dos roteiros e dos scripts dos cinco capítulos, e fotos escondidas dos bonecos no 4.0. **Não validado:** partida jogada por uma pessoa.

---

## 2026-12-28 — Claude — fio arrebentado com faísca, marca no forro e mancha que dobra na quina

**Estado:** branch `feat/escala-do-personagem`, enviada e integrada em `main` a pedido do usuário. O mesmo está na outra versão.

- **Luminária caída** (`abandono/kit.gd`, `pendurar`): um fio inteiro segura a ponta alta; o da ponta baixa está meio arrebentado, com fiapos de cobre. Lado, tombo e giro variam conforme o lugar.
- **Faíscas** (`abandono/faiscas.gd`, novo): saem do fio partido na batida em que as luzes piscam (`ultima_batida` de `chapter_world.gd`). Sem energia no prédio, ou no corredor quando é ele, não há faísca.
- **Marca no forro** (`marca_da_calha`): tinta mais clara do tamanho da luminária, com a beirada suja. `CALHA` é a medida depois de `escala/formas.gd` (1,23 x 0,055 m).
- **Manchas** (`abandono/dobras.gd`, novo): mofo, trinca e infiltração a menos de 30 cm de uma quina encostam nela e continuam no teto, no chão ou na parede vizinha. A infiltração cresce em vez de andar, porque a goteira cai dela. Pocinha a menos de 75 cm da parede deixa o pé dela úmido. Reboco quebrado só dobra se já toca na quina.
- Dois mofos (arquivo e reuniões) tinham ficado dentro do forro quando ele baixou; voltaram para a parede.

**Cuidado:** `dobras.gd` acha as quinas pela colisão, então roda três passos de física depois da montagem. Mancha nova não precisa de nada: a regra vale para todo decalque de `textures/abandono`.

**Testes:** `abandono_tests.gd` ganhou "faíscas" e "dobras".

**Validado nesta versão:** suíte completa com código 0 e 15 `_TEST_OK`; escala com 0 falha em 1275, abandono 0 em 66865 e `prop_layout` 0 em 97; fotos escondidas das luminárias e das manchas dos dois primeiros andares.

**Não validado:** partida jogada por uma pessoa; fotos das manchas do 3º andar.

---

## 2026-12-28 — Claude — luminárias, maçaneta dos dois lados e luz na fachada

**Estado:** commitado na branch local `feat/escala-do-personagem`, sem envio ao GitHub. O mesmo está na outra versão.

**Pedido do usuário (5 pontos, com fotos):**

- **Luminária caída atravessando o teto:** `lampada_apagada(..., solta=true)` (`abandono/kit.gd`) agora pende torta abaixo do forro, por um fio em cada ponta; cada fio sai de um furo no gesso (`furo_no_forro`). A do corredor do térreo foi de z -12,4 para -9,2, porque no lugar antigo entrou uma acesa.
- **Modelo antigo de luminária:** sobrava no almoxarifado, na copa e na sala de pessoal. Essas salas (`novas_salas.tscn`) usam cópias do modelo com outro nome (`scenery_models/variant_*`); `Formas.modelo()` acha o arquivo de origem pelo `source_scene`.
- **Vazamento de luz na fachada:** só no Ultra. O foco laranja da rua (`ultra_graphics.gd`, `RUA`) nascia do lado de fora e pintava um círculo na parede. Agora nasce rente ao vidro, por dentro. O claro no alto do 3º andar é a arandela de lá e continua.
- **Maçaneta:** o modelo só tem de um lado; `portas.gd` (`macaneta_de_tras`) espelha na outra face e ela gira junto.
- **Luz que pisca sem lâmpada:** `escala/luminarias.gd` (novo) põe luminária no fundo do corredor do térreo e em todo o subsolo, onde havia só uma caixinha escura (arandela na escada, fluorescente nas salas).

**Cuidado:** na escada de serviço o modelo da arandela foi movido no editor, longe do nó dela. Meça pela caixa do modelo, não pela posição do nó.

**Testes:** `escala_tests.gd` ganhou o grupo "lâmpadas" (toda luz que pisca tem lâmpada) e confere maçaneta nas duas faces e as luminárias de `novas_salas`.

**Validado nesta versão:** suíte completa com código 0 e 15 `_TEST_OK`; medidas de escala com 0 falha em 1216 e `prop_layout` 0 em 97; fotos escondidas da luminária caída, dos furos, das portas, da escada do subsolo e, no Ultra, da fachada, da frente, da reunião e da recepção.

**Não validado:** partida jogada por uma pessoa.

---

## 2026-12-27 — Claude — prédio na escala do personagem

**Estado:** commitado na branch local `feat/escala-do-personagem`, criada a partir da branch das notas e câmeras, sem envio ao GitHub. O mesmo está na outra versão.

**Pedido do usuário:** branch nova com tudo na altura do personagem, incluindo portas e teto; e procurar objetos achatados ou deformados. O personagem não mudou (cerca de 1,72 m, olhos a 1,60 m).

**Como funciona (`scripts/escala/`):** o prédio é montado como antes e `escala.gd` ajusta tudo depois de `cenario_editavel.tscn` ser aplicado (`main.gd`, `apply_authored_scenery`). Nenhuma posição do código nem do editor mudou, porque os IDs do cenário dependem delas. **Para mover um objeto, continue mexendo no lugar de sempre; as medidas ficam em `medidas.gd`.**

| | Antes | Agora |
|---|---|---|
| Teto | 3,00 m | 2,70 m |
| Portas internas | 1,50 x 2,50 m | 1,00 x 2,10 m |
| Maçaneta | 1,27 m | 1,07 m |
| Mesas | 1,08 m | 0,80 m (balcões 0,90 m) |
| Cadeiras | variavam | 0,92 m |

- **`teto.gd`:** a laje cresce para baixo, sem abrir fresta para o andar de cima. Descem junto luminárias, luzes, câmeras, manchas, mofo, dutos e placas. `computer.camera_positions` virou a única fonte da posição das câmeras. CAM-03, 04 e 07 andaram de 0,3 a 0,8 m para o lado, porque com a lente mais baixa um móvel ou placa entrava na frente.
- **`portas.gd`:** folha, batente, maçaneta, colisão e a parede em volta, inclusive nas portas que só fazem cena. As portas de vidro da entrada ficaram do tamanho que tinham, só com a maçaneta mais baixa. `door.out_of_wall()` tira da parede quem salvou rente ao batente antigo.
- **`mesas.gd`:** o tampo desce com tudo o que está em cima. A figura da CAM-00 agora fica sentada na cadeira, como o texto da história já dizia.
- **`formas.gd` e `formas_partes.gd`:** arbustos, blocos de notas, luminárias, vassouras, quadros de luz, gaveteiros, rádios, abajures, livros, lixeiras e plantas voltaram à proporção do modelo original.

**Não mexido de propósito:** extintores (pedido do usuário; seguem 1,5x esticados), estantes, caixas de papelão, escadas, marquise e fachada.

**Diferença desta versão:** `cast_shadows.gd` copia cada peça ao montar, então `escala.gd` refaz as sombras no fim. Na 4.7 isso não existe.

**Testes:** `escala_tests.gd` entrou na suíte e mede tudo isso sala por sala. `prop_layout`, `abandono`, `late_chapters` e `chapter_tests` usam as medidas novas.

**Validado nesta versão:** suíte completa (`--smoke-test`) com código 0 e 15 `_TEST_OK`; 1084 medidas sem falha; as 35 salas fotografadas de dois cantos, as oito gravações e o modo Ultra olhados em foto. As fotos dos andares do mapa do Tab foram refeitas depois da suíte.

**Não validado:** partida jogada por uma pessoa. Nas gravações `h2006_a`, `b` e `c` as paredes do 3º andar saem riscadas; já era assim antes desta mudança. A luz pré-calculada de `scenes/bake/` (desligada por padrão) é do prédio antigo e teria de ser refeita antes de alguém ligar.

---

## 2026-12-27 — Claude — prancheta das notas, folhas, copo caído, câmeras, letreiros e plantas

**Estado:** commitado na branch local `feat/video-e-mapa`, sem envio ao GitHub. O mesmo está na outra versão.

**Pedido do usuário (sete prints):** prancheta 3D nas notas lidas com a folha dobrando; canetas e borracha flutuando; folhas das mesas tão bonitas quanto o documento aberto; tirar o pé que sobra na câmera; nome da sala só na porta, não em cima dela; conferir se as plantas da parede estão atuais.

**Notas lidas (`huds/notes_clipboard.gd`, `shaders/clipboard_sheet.gdshader`):** cada documento é uma ou mais folhas presas numa prancheta 3D. Clique embaixo passa; clique em cima, botão direito ou roda voltam; a lista e as setas também. O texto é dividido em folhas sem perder linha. Só desenha com a aba aberta.

**Folha única:** `huds/paper_page.gd` é a mesma folha do documento aberto, usada na prancheta e em `Art.paper` (mesas). Na mesa o título é o do aviso de interação e o corpo é rabisco ilegível de propósito: algumas leituras só liberam mais tarde. `handover` e `staff_register`, gravados como caixas em `novas_salas.tscn`, são trocados em `exploration.gd`. O relatório da impressora foi para dentro da mesa.

**Copo caído (`papelaria.gd`):** o modelo `stationery_supplies` vem em pé, como mostruário. O script deita o copo e espalha as peças em tamanho real, com uma variante por lugar (recepção, almoxarifado, técnica).

**Câmeras (`security_camera_layout.gd`):** o corpo estava virado para trás, com a lente e o LED grudados no pé. O pé é cortado da malha por partes conectadas, o corpo gira 180° e toda câmera tem haste até o teto. `Lens` não mudou: a imagem dos monitores é a mesma. Os tripés da sala de equipamentos estavam de ponta-cabeça.

**Letreiros:** saíram os que ficavam sobre portas (almoxarifado, copa, pessoal, 3º andar, subsolo, escada de serviço). O que só eles diziam foi para a folha da porta (`world.door_subtitle`). "PAVIMENTO — PESQUISA COMPORTAMENTAL" foi para a parede ao lado, porque ficava em cima da porta falsa do capítulo 4. "SAÍDA / ESCADA DE SERVIÇO" (vão do 3º) e "SAÍDA / SEGURANÇA" não existem mais.

**Plantas da parede:** as três estavam velhas (faltavam salas, escadas e portas) e foram refeitas com as medidas do jogo montado. A da segurança e a do 2º andar são giradas para quem lê naquela parede. 3º andar não aparece. O gerador agora é `tools/create_floor_plan.py`, chamado por `tools/build_signage.ps1`; o `.mjs` antigo saiu.

**Validado nesta versão:** suíte completa (`--smoke-test`) com código 0 e 14 `_TEST_OK`, já com tudo junto; conferência das salas do abandono com 0 falhas; fotos das folhas, copos, câmera, portas, plantas da parede e prancheta (parada e com a folha no meio da dobra), olhadas uma a uma. As fotos dos andares do mapa do Tab foram refeitas depois da suíte.

**Não validado:** partida jogada por uma pessoa.

---

## 2026-12-27 — Claude — imagem no vidro das TVs, porta e luminária da escada, objetos das mesas

**Estado:** commitado na branch local `feat/video-e-mapa`, sem envio ao GitHub. O mesmo está na outra versão.

**Pedido do usuário (com três prints):** a imagem dos monitores tem de parecer que está na tela; a porta da pesquisa atravessa a parede; luminária em cima da janela da escada. Depois: conferir se o que está nas mesas (luminária, telefone) combina com o lado da mesa.

**TVs:** a imagem era um retângulo solto na frente do aparelho. Agora sai do próprio vidro do modelo (`Art.crt_glass`, recortado de `crt_monitor.glb`), curvo e recebendo a luz da sala. `crt_screen.gdshader` corta as laterais da câmera em vez de achatar. Vale para as quatro da segurança e, com cor lisa, para as do 3º andar e do subsolo (`sector_kit.tube`).

**Escada de serviço:** a porta `PESQUISA — SEM REGISTRO` foi 16 cm para oeste (`PORTAL` em x -8,96) e a parede dela acompanhou. Saíram os dois tocos de corrimão que furavam a parede. A luminária saiu da frente do vidro.

**Mesas:** as 33 mesas foram vistas de cima. Regra: gaveta é o lado de quem senta, e o objeto olha para lá.
- As quatro luminárias tinham a cúpula virada para longe de quem senta. No modelo ela aponta para -z, então a luminária vai virada 180° em relação à mesa. O ponto de luz da segurança e o da simulação ficavam fora da cúpula e agora estão dentro.
- Telefone da recepção e o do arquivo do 3º andar viraram para quem usa. O texto do visor boiava 4 cm acima do aparelho e foi deitado no visor.
- Mesas viradas (gaveta contra a parede ou longe da cadeira): almoxarifado, as duas do canto da administração, laboratório, console das transmissões e sala branca. `world.table` e `kit.table` ganharam o ângulo.
- Terminal da TI estava de costas para a cadeira, na beira da mesa: foi para o fundo, de frente para ela.
- Rádio e fichário da copa, caderno do pessoal e gravador do laboratório viraram. Impressora e prancheta da segurança não se encostam mais nem passam da mesa.

As fotos do mapa do Tab foram refeitas.

**Testes novos** em `architecture_tests.gd`: imagem dentro do corpo da TV, batente fora da parede do prédio, luminária de parede longe de janela, e objeto de mesa virado para quem senta.

**Validado nesta versão:** suíte completa (`--smoke-test`) com código 0 e 14 `_TEST_OK`; conferência das salas do abandono com 0 falhas; fotos das TVs, da porta, da escada e das mesas, olhadas uma a uma.

**Não validado:** partida jogada por uma pessoa.

---

## 2026-12-27 — Claude — tela de vídeo com qualidades prontas e mapa do Tab com foto de cima

**Estado:** commitado na branch local `feat/video-e-mapa`, criada da principal desta versão, sem envio ao GitHub. O mesmo está na outra versão.

**Pedido do usuário:** qualidades prontas como nos outros jogos, com os valores do print dele como padrão; o Ultra como um extra que soma com qualquer uma, com outro nome; os modos de tela no mesmo lugar; FXAA ligado, com opção de desligar no avançado. No mapa do Tab, usar algo como o mapa 3D: visto de cima, com portas e objetos, andares liberados conforme a história e só com os nomes do jogo.

**Vídeo (`game_settings.gd`, `chapter_ui.gd`):**
- Configurações > Vídeo: Baixo, Médio, Padrão (recomendado) e Alto. Mudou algo no Avançado, a tela diz que está personalizada.
- O padrão do jogo agora é o ajuste do Rhuan, no lugar do escolhido pelo Lucas em 2026-12-01. Muda: sombra de lâmpada até 4 m (era 14), CCTV a 1 Hz e 10 % (era 6 Hz e 20 %), render 95 % (era 90 %). Quem já tem preferências salvas continua com as suas.
- Por qualidade (Baixo/Médio/Padrão/Alto): render 60/80/95/100 %, filtro de sombra 0/1/2/3, mapa de sombras 1024 em todas, 2048 no Alto (o 4.0 não separa lua e lâmpada nem tem qualidade de objetos).
- A sombra do cenário fica ligada até no Baixo: sem ela a luz da lua atravessa a parede e clareia o prédio.
- Ultra Graphics virou **High Texture** na tela. A chave salva (`ultra`) e o arquivo não mudaram de nome.
- Modos de tela: `modo_janela` no lugar de `fullscreen`; quem tinha tela cheia salva continua em tela cheia.
- O filtro de imagem (Anime) não faz parte das qualidades: trocar de qualidade não mexe nele.
- O título das telas cortava o acento das maiúsculas; ganhou folga no topo.

**Mapa do tablet (`live_floor_map.gd`, `hud_tablet.gd`):** o fundo é uma foto de cada andar sem luz nem teto. Quem faz a foto é `floor_plan_export.gd` (`tools/godot.ps1 -Mode planta`). Portas (com o arco de abertura), câmeras e Daniel continuam ao vivo. Vulto, duplo e Mêmesis ficam fora da foto, para o mapa não entregar a história. O 2º andar entra na lista quando a escada pode abrir; 3º e subsolo seguem as etapas de antes (20 e 37). O mapa mostra sempre o andar em que o jogador está.

**Atenção:** moveu parede ou móvel, refaça as fotos, senão o mapa do Tab fica antigo.

**Validado nesta versão:** suíte completa (`--smoke-test`) com código 0 e 14 `_TEST_OK`, um deles novo (`VIDEO_SETTINGS_TEST_OK`); conferência das salas do abandono com 0 falhas; fotos da tela de vídeo e do tablet nos quatro andares, olhadas uma a uma; troca entre os três modos de tela. O peso das qualidades só foi medido direito no 4.7; aqui a medida oscilou, com o jogo do usuário aberto ao mesmo tempo.

**Não validado:** partida jogada por uma pessoa, placa de vídeo fraca e tela cheia num monitor de verdade (a troca de modo foi testada numa área de trabalho invisível).

---

## 2026-12-27 — Claude — mão segurando a lanterna de verdade, com movimento

**Estado:** na branch `feat/mapa-objetos`, enviada ao GitHub em 2026-12-27 a pedido do usuário. O mesmo está na outra versão. Esta versão (4.0) foi para o `main` por pull request, que também encerrou o PR 1; a 4.7 segue só na branch dela.

**Pedido do usuário:** o jeito que a mão segura a lanterna não fazia sentido; ver se dá para pôr mais movimento nela. Abrir porta fica sem gesto.

**Causa:** no 4.7 a mão aparecia aberta, com a lanterna encostada na palma. Os ossos dobravam, mas a pele não: desde o Godot 4.6 a malha não segue mais o esqueleto pai sozinha. `mao_lanterna.tscn` agora diz `skeleton = NodePath("..")`. No 4.0 a linha não muda nada. Malha com pele posta à mão numa cena precisa dela; modelo importado já vem certo.

**Pegada (vale nas duas versões):** os dedos passavam até 14 mm longe do cano, e a base da mão entrava 12 mm nele. Mão, dedos, polegar e antebraço foram recalculados sobre a malha: cada dedo fica a no máximo 2 mm do cano. Tudo continua editável na cena, como o README explica.

**Movimentos (`hand.gd`, `mover("nome")`):**
- `sacar`: a mão sobe ao pegar a lanterna e ao voltar de documento ou monitor, em vez de surgir pronta.
- `clicar`: o polegar aperta quando se liga ou desliga (F).
- `usar`: a mão vai à frente ao interagir com qualquer coisa que não seja porta.
- Ao virar a câmera, a mão atrasa um pouco. O facho acompanha a mão, no máximo uns 3 graus.

**Testes:** `chapter_tests.gd` confere que a pele segue o esqueleto, que os cinco dedos encostam no cano e que cada gesto volta ao lugar. A conta antiga do polegar tratava a lanterna como reta, mas o modelo tem 2 graus de inclinação; por isso ela aceitava o polegar longe do cano.

**Validado nesta versão (Godot 4.0):**
- Suíte completa (`--smoke-test`): código 0 e 13 `_TEST_OK`.
- Conferência das salas do abandono: 0 falhas.
- Fotos da mão isolada, no jogo e no meio de cada gesto, olhadas uma a uma.

**Não validado:** a sensação dos movimentos com uma pessoa jogando; as fotos mostram a pose, não o ritmo.

---

## 2026-12-27 — Claude — rua com asfalto e calçada separando o pátio

**Estado:** na branch `feat/mapa-objetos`, enviada ao GitHub em 2026-12-27 a pedido do usuário, sem pull request. O mesmo está na outra versão.

**Pedido do usuário:** a rua tracejada ao lado de onde o jogador nasce era uma chapa cinza; pôr asfalto nela e separá-la do estacionamento.

**No jogo (`game/scripts/rua.gd`):**
- A rua era uma floreira do código esticada no editor (z 30,8 a 37,4). A peça e a posição continuam as mesmas; ela só ganhou asfalto próprio, mais escuro que o do pátio, com marca de pneu, remendo e poça na sarjeta (`rua` no `aged_architecture.gdshader`).
- Entre a rua e o pátio há agora calçada com meio-fio, amarelo perto da entrada, e uma entrada rebaixada para carro em x 0,5 a 6,5. Do outro lado da rua também há calçada.
- Das três filas de traço ficou a do meio, amarela e gasta; nas beiradas entrou linha contínua. As outras duas faziam pista de 2 m.
- Saíram as "rachaduras" de arame do pátio, que o asfalto novo já desenha, e o mato do meio da rua foi para a beirada.
- A tinta gasta (`weathered_road_paint.gdshader`) perdeu o quadriculado; isso vale também para as vagas.

**Onde mexer:** as medidas são constantes no topo do `rua.gd`. O meio-fio tem 7 cm de propósito: o jogador não pula, e a cápsula dele só sobe até uns 8 cm.

**Teste novo:** em `architecture_tests.gd`, o jogador atravessa a calçada a pé, ida e volta, pelo meio-fio e pela entrada dos carros.

**Validado nesta versão (Godot 4.0):**
- Suíte completa (`--smoke-test`): código 0 e 13 `_TEST_OK`.
- Conferência das salas do abandono: 0 falhas.
- Fotos de seis pontos da rua, com Ultra ligado e desligado, olhadas uma a uma.
- Peso na placa (RTX 4060, 1280x720): 4,1 a 5,1 ms com a rua nova e 4,1 a 5,1 ms sem ela; a diferença some na oscilação.
- Mapa 3D (`docs/mapa/mapa.html`) medido e gerado de novo: saíram os traços e os arames, entrou a calçada. As pedras do meio-fio são MultiMesh e não aparecem nele.

**Não validado:** partida jogada por uma pessoa e placa de vídeo fraca.

---

## 2026-12-27 — Claude — buracos com fundo, goteiras, subsolo no F4 e asfalto

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. O mesmo está no 4.7 (`feat/godot-4.7-andar3`).

**Pedido do usuário:** manter o abandono como estava e acrescentar buraco na parede com cara de fundo; mais variação nas manchas; lógica na água (mancha no teto = goteira e pocinha no andar de cima); entrar no subsolo pelo F4; asfalto melhor na rua do começo.

**No jogo:**
- **Buracos:** dez paredes têm agora um buraco com tijolo e profundidade. É um plano com mapa de profundidade (`buraco.gdshader`), sem furar a parede nem baixar modelo: ela continua inteira e a colisão não muda.
- **Variação:** 10 rebocos, 9 mofos, 7 infiltrações, 4 rachaduras e 6 buracos. O jogo distribui os modelos em sequência, então nenhum volta antes de todos passarem, e na volta vem espelhado, com outra inclinação e outro tom.
- **Água:** onze prumos descem o prédio a partir do telhado (`goteiras.gd`). Cada mancha de teto tem em cima dela uma goteira fraca (uma gota a cada 5 a 11 s) e uma pocinha, no mesmo ponto. Sem som.
- **F4:** a porta do subsolo abre com o modo desenvolvedor ligado, entra e volta. Não destranca nada na história.
- **Asfalto:** a foto usada era barro com folhas. Dela ficaram só as folhas; o resto é piche com brita, remendo e rachadura, feito no `aged_architecture.gdshader`.

**Onde mexer:**
- `tools/texturas_abandono.py` faz as texturas novas a partir das fotos que já estavam no projeto. Só gera o que falta: apague um PNG para refazer.
- `k.reboco`, `k.mofo` e `k.trinca` não recebem mais o número do modelo. `k.infiltracao` só pode ser usada pelo `goteiras.gd`.
- O material do asfalto fica guardado em `cenario_editavel.tscn`. Mudar só o `materials.gd` não muda a rua.

**Teste novo:** dentro do `ABANDONO_TEST_OK`: toda mancha de teto tem goteira ou telhado em cima, toda pocinha tem de onde pingar e fica em chão livre, nenhuma sala repete o mesmo modelo igual, buraco não leva outra mancha por cima e parede quebrada não pega folha de porta. No `LATE_CHAPTERS_TEST_OK`: sem F4 o subsolo continua fechado, com F4 entra e volta, e a história continua trancada.

**Validação:** suíte completa com código 0 e 13 `_TEST_OK` no 4.0 e no 4.7, com o código final. Fotos da rua, da gota, do subsolo pelo F4 e dos buracos nas duas versões; as salas, os rebocos, as rachaduras e o mofo foram fotografados numa versão ou na outra. Peso (4.0, RTX 4060, 1080p): asfalto novo e buraco a 90 cm ficaram dentro da variação da medida. Mapa 3D medido de novo: nada mudou nele, porque buraco e pocinha não entram como objeto. **Não validado:** partida jogada por uma pessoa e placa de vídeo fraca.

---

## 2026-12-27 — Claude — prédio com cara de abandonado, sala por sala

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. As mesmas peças estão no 4.7 (`feat/godot-4.7-andar3`). A versão de antes do prédio empilhado (`feat/antes-do-predio-empilhado`) não foi tocada.

**Pedido do usuário:** deixar o prédio com mais cara de abandonado e pôr objeto onde faltava, sem mudar a história. Dez agentes, cada um numa branch `feat/abandono-g01` a `g10`, revisados antes de juntar.

**No jogo:**
- Mofo, reboco caído, poeira, papel e móvel largado nas salas, corredores e escadas dos três andares. É abandono de dois anos, não ruína. O subsolo só ganhou móveis e continua limpo de propósito: ele ainda funciona.
- Os dois sanitários, que eram salas vazias, ganharam vaso, pia, espelho e cabine. Nenhum modelo foi baixado.
- Plantas secas, portas mais gastas e água escorrida nas paredes, pior no 2º andar.
- O piso do sanitário do 2º andar era de madeira; virou piso frio, como o da TI, e o som do passo acompanha.
- As paredes da escada de serviço que piscavam dentro da administração, da segurança, da TI e do RH param agora no meio da parede.

**Onde mexer:** `game/scripts/abandono/<sala>.gd`, um arquivo por sala. `kit.gd` tem as ferramentas, `louca.gd` a louça e `abandono.gd` monta tudo no `main.gd`.

**Não mexer sem pensar:**
- Tudo entra **depois** da cena editável, que reconhece peça pela posição, e só acrescenta: nada do cenário nem da história é movido.
- O corredor repetido do capítulo 3 fica de fora: ali o jogador procura o que mudou, e lixo novo viraria pista falsa. A recepção reproduzida recebe a mesma montagem da original.
- O chão que a história usa está em `PROTEGIDO`, em `abandono_tests.gd`.
- No Godot 4.0, `find_children` com filtro diferente de `"*"` não desce por dentro de nó cujo nome não bate.

**Teste novo:** `ABANDONO_TEST_OK`, dentro da suíte. Confere se cada peça cabe na sala, está apoiada, não tapa porta, câmera nem interação, e se o jogador ainda chega em tudo. São agora 13 `_TEST_OK`.

**Mapa 3D:** atualizado, com o filtro "Só o que entrou para o prédio parecer abandonado". A revisão compara agora a forma real das peças, não só a caixa em volta. Tipo de objeto novo entra no fim de `TYPES`.

**Validação:** suíte completa com código 0 e 13 `_TEST_OK` no 4.0 e no 4.7, com o código final. O teste das salas acusa quando um defeito é posto de volta de propósito (objeto boiando, lixeira na frente da porta). Fotos das salas nas duas versões, olhadas por mim. Mapa: 47 etapas da história na mesma ordem, nenhum trecho sem passagem, nenhum achado novo. Peso no 4.0 (RTX 4060, 1080p): de +0,5 a +1,2 ms por quadro na maioria das salas, medido antes dos últimos ajustes de posição. **Não validado:** partida jogada por uma pessoa e a luz assada (opção desligada por padrão) com as peças novas.

---

## 2026-12-26 — Claude — página do mapa 3D com o prédio empilhado

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. Nada do jogo mudou.

**Pedido do usuário:** atualizar o mapa 3D para o prédio novo.

**Na página (`docs/mapa/mapa.html`):**
- "Mapa atual" mostra o 3º andar em cima do 2º, a torre da escada de serviço com o lance extra e o telhado novo, medidos do jogo 4.0. O caminho da história até o 3º andar é todo a pé.
- "Mapa novo" ficou só com o que ainda é ideia: subsolo embaixo do prédio, com a descida até ele. O subsolo do jogo continua no bolsão, como o usuário pediu.
- "O 3º andar ficava fora do prédio" e "Pontas vazias no 3º andar" passaram para corrigidos.
- Botão "Pela rua": enquadra o prédio inteiro (antes cortava a direita).

**Ferramentas:** saíram de `mapa_sketch.py` e `mapa_novo.py` as contas que empurravam o 3º andar para cima do 2º; agora ele é medido no lugar. As regras de tranca passaram a valer também para o "Mapa atual". Em `mapa_corrigidos.json`, cinco correções do 3º andar foram para a posição nova; a da luz de emergência do lance extra saiu, porque aquela escada não existe mais (30 viraram 29).

**Validação:** gerador com todas as travas (47 etapas da história na mesma ordem, nenhum trecho sem passagem, nenhum achado novo na revisão); autoteste da revisão com código 0; capturas da página num navegador sem janela, olhadas por mim; edição de uma caixa da Observação gravada em arquivo de teste, com o centro igual ao medido no jogo. **Não validado:** edição do 3º andar aplicada de verdade no jogo; página em celular.

---

## 2026-12-26 — Claude — prédio empilhado e Ultra Graphics também no 4.0

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub.

**Pedido do usuário:** aplicar no 4.0 a opção Ultra Graphics e o mapa novo do 4.7.

**Prédio empilhado:** o mesmo código do 4.7 (`ab0d4a9` e `4a0419f`). O 3º andar fica em cima do 2º, com acesso a pé pelo lance extra da escada de serviço e bloco cego visível por fora. O subsolo, o corredor repetido e a recepção reproduzida seguem nos bolsões. Os detalhes e os cuidados estão no `docs/HANDOFF.md` da pasta do 4.7, entrada "3º andar empilhado". Checkpoint salvo no bolsão antigo volta no andar novo.

**Ultra Graphics:** botão no topo de Configurações → Qualidade de luz, chave `ultra`, **desligada por padrão**. Mesmo conteúdo do 4.7, com três diferenças:
- **Tom da imagem:** o 4.0 não tem AgX. Usa Filmic com exposição 1,7 e luz ambiente 0,17 (`screen_filters.gd`), escolhidos comparando fotos com o 4.7. ACES afundava o escuro.
- **Chuva e poeira:** `CPUParticles3D`, como o resto do 4.0.
- **Névoa:** um pouco mais fina que no 4.7 nas salas.

**Nas duas versões:** gota de chuva a menos de 4 m da câmera some aos poucos; colada na câmera ela virava uma barra branca na tela.

**Página do mapa 3D:** atualizada depois, na entrada de cima.

**Validação:** suíte completa com código 0 e 12 `_TEST_OK` no 4.0 e no 4.7; capítulos 3 a 5 do 4.0 com o Ultra ligado; botão acionado por código no menu, com a preferência gravada; fotos do 4.0 ao lado das do 4.7 em 12 lugares, olhadas por mim. Peso na RTX 4060 em 1080p, 4.0, ligado menos desligado: recepção +2,5 ms, rua +1,5 ms, RH +1,2 ms por quadro. **Não validado:** partida jogada por uma pessoa e luz assada com o prédio novo.

---

## 2026-12-25 — Claude — teste em segundo plano não prende mais o mouse

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub.

**Problema (relatado pelo usuário):** durante os testes escondidos o mouse dele ficava preso num quadrado do tamanho da janela do jogo. A área de trabalho invisível dividia a estação de janelas com a dele, e a captura do mouse (`ClipCursor`) vale para a estação inteira.

**Correção:** `tools/segundo-plano.ps1` cria uma estação de janelas própria. Vale para tudo que usa `Invoke-SegundoPlano`.

**Validação:** trava do mouse medida durante as suítes do 4.0 e do 4.7 rodando juntas: 7.971 medidas, nenhuma presa; as duas com código 0 e 11 `_TEST_OK`. **Não validados de novo:** os modos `shadows`, `export` e `mapa`.

**No 4.7:** o 3º andar empilhado está na branch local `feat/godot-4.7-andar3`, esperando o usuário testar. Aqui no 4.0 nada do jogo mudou.
---

## 2026-12-24 — Claude — dois extintores do corredor e a skill do mapa

**Estado:** commitado neste PC, sem envio ao GitHub: `feat/mapa-objetos` (4.0) e `feat/godot-4.7-mapa` (4.7).

**Pedido do usuário:** colocar no jogo as posições que ele editou no mapa e transformar o processo numa skill.

**No jogo (4.0 e 4.7), corredor do térreo:**
- O extintor que estava no chão, do lado do arquivo, foi para a parede: base a 1,25 m do piso.
- O do lado do quadro de avisos desceu 26 cm e andou 1,15 m; não fica mais em cima do quadro.
- As alturas são as que o usuário escolheu (pontas de cima a 1,84 m e 1,70 m), acima do 1,60 m que a revisão usa como normal. Não "corrigir".

**Ferramentas:**
- Skill `.claude/skills/mapa-vesper/`: abrir o mapa, aplicar o que foi editado, conferir nas duas versões.
- `tools/mapa_editar.py --conferir` mede se a peça ficou onde a pessoa pôs e passa a edição de `mapa_edicoes.json` para `mapa_aplicadas.json`. Não confere giro. A revisão não reclama mais da altura de peça que está nesse arquivo.
- O `-Mode test` da pasta 4.7 ainda abre janela; o comando oculto está na skill.

**Continuam no chão ou altos, sem mexer:** no chão, copa, almoxarifado, pessoal e corredor do 2º andar; altos, recepção e sala técnica.

**Validação:** suíte `test` com código 0 nas duas versões; as duas medidas e comparadas (nenhuma porta diferente; só duas peças sem largura, a 5 cm uma da outra, na Segurança, que não são desta mudança); `--conferir` achou os dois extintores no lugar; fotos do corredor nas duas versões, olhadas por mim. **Não validado:** luz assada; edição com giro e edição no subsolo aplicadas de verdade.

---

## 2026-12-24 — Claude — Revisão no mapa novo e edição de posição

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. **O jogo não mudou.**

**Pedido do usuário:** ver a Revisão no mapa novo e poder mover um objeto ali, com a posição salva para o agente aplicar no jogo.

**O que mudou:**
- Objetos e Revisão têm "Mapa atual | Mapa novo" (antes "Minha ideia"). A Revisão abre no mapa novo. `tools/mapa_novo.py` leva cada objeto para lá: térreo e 2º andar iguais, 3º andar em bloco, subsolo sala por sala, **com posição aproximada**, porque as salas mudam de tamanho.
- Qualquer objeto tem "Editar posição": arrastar, setas, altura e giro. Vermelho é o jogo, azul é a posição da pessoa.
- `python tools/mapa_editar.py --abrir` serve a página só neste computador e grava em `tools/mapa_edicoes.json`. Aberta como arquivo, a página salva só no navegador.

**Para aplicar no jogo:** `python tools/mapa_editar.py --lista` mostra a peça, o centro antes e depois em coordenadas do jogo, e o giro. O código da edição inclui a caixa de hoje; depois de aplicar e medir de novo, a edição aparece como "NAO ACHEI", que é o esperado.

**Achado:** cinco extintores ficam no chão (copa, almoxarifado, corredor, pessoal e corredor do 2º andar). A revisão só listava os três altos. Não mexi: o usuário vai posicionar.

**Validação:** página testada no Edge invisível com o servidor real: arraste, altura, giro, proposta, desfazer, troca de mapa, gravação e recusa de dados inválidos ou de outro site. **Não validado:** aplicar uma edição no jogo; toque em celular real.

---

## 2026-12-24 — Claude — aba Revisão no mapa e 30 correções de posição

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. As mesmas correções estão no 4.7, na branch local `feat/godot-4.7-mapa`.

**Pedido do usuário:** corrigir sem pedir licença o que estivesse claramente errado (altura, janela tapada, porta que bate, peça atravessada), marcar no HTML o que foi corrigido e deixar o resto para ele decidir. Sem mudar a história.

**Corrigido (30 itens; antes e depois de cada um na aba Revisão do mapa, na pasta do 4.0):**
- **Altura e apoio:** luminárias encostadas no teto (recepção, marquise, segurança, arquivo, técnica, topo da escada) e a do patamar presa na parede; luzes de emergência do 3º andar no teto; aviso da técnica e placa do rack 2B na parede; projetor em cima da mesa de reunião; placa do corredor do 2º andar com chapa e hastes; livros apoiados nas tábuas do RH e do arquivo histórico.
- **Janelas:** duas placas da escada e a grade de ventilação saíram da frente do vidro; a janela leste da reunião andou 30 cm para sair de trás do pilar.
- **Portas:** laboratório, perfis, servidores, RH e arquivo histórico abrem para dentro da sala. Trancas e gatilhos iguais.
- **Atravessadas ou apertadas:** estante da segurança, caixa de força do 3º andar (estava de lado), passagem da gerência com 84 cm.
- **Placas que não dava para ler:** as três da escada estavam 2 mm dentro da chapa escura, e o letreiro da portaria, meio dentro da viga.

**Esperando o usuário (não mexi):** os três extintores altos, a pedido dele; a etiqueta "CAM-04 / RACK 2B — PORTA 07", escondida atrás da planta de emergência, porque é pista; `it_terminal` 5 cm acima da mesa e `test_switch` no ar atrás do terminal, porque a história usa.

**Aba Revisão (`docs/mapa/mapa.html#revisao`):** duas listas, "Corrigido pelo Claude" e "Esperando você". Clicar num item leva até ele e mostra em vermelho o lugar errado e em azul o certo. As respostas ficam só no navegador; "Copiar minhas respostas" gera o texto para colar no chat, com o código de cada item.
- `tools/mapa_revisao.py` procura os erros na medição (`map-export.json`), sem print. `WAITING` diz o que espera o usuário; `FEITO` tem o texto do que foi corrigido.
- `tools/mapa_corrigidos.json` guarda como era antes. Para acrescentar: medir **antes** de corrigir, escrever o texto em `FEITO` e rodar `python tools/mapa_revisao.py --guardar antes.json`. **O comando reescreve o arquivo inteiro** com o que achar nessa medição.
- O gerador para se aparecer achado novo que não esteja em `WAITING`, ou se um objeto corrigido sumir ou for parar longe.
- Na aba História, os 12 problemas já resolvidos aparecem em verde. A ideia agora parte do prédio corrigido.

**Validação:** check dos 88 scripts sem erro; suíte `test` completa com código 0; checagens novas em `architecture_tests.gd` (as cinco portas e o projetor na mesa); nova medição sem nenhum erro claro sobrando; capturas das salas e closes das peças, olhados por mim; página testada no Edge invisível (três abas, respostas, cópia do texto, os 36 itens dentro da tela, largura de celular). A planta do térreo no tablet, que faltava ver na entrada anterior, já foi vista na tela.

**Não validado:** planta do 2º andar no tablet, na tela; luz assada com as luminárias e paredes novas; o botão de copiar com a área de transferência real (só o texto gerado foi testado).

---

## 2026-12-24 — Claude — correções do mapa no térreo e no 2º andar

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. As mesmas mudanças estão no 4.7, na branch local `feat/godot-4.7-mapa`.

**Pedido do usuário:** aplicar no jogo a ideia do mapa para o térreo e o 2º andar, nas duas versões, sem mudar a história. Subsolo e 3º andar empilhados ficaram fora desta etapa.

**O que mudou:**
- **Gerência (2º andar):** a sala da frente que não tinha porta ganhou porta para o corredor, luz e móveis. Sem item de história.
- **Janelas da frente do 2º andar:** deslocadas para x = ±3,075 e ±5,675; a divisória do corredor não corta mais o vidro.
- **Copa:** janela real na fachada leste. Saíram a parede interna duplicada de `novas_salas.tscn` e as três paredes de `cenario_editavel.tscn` que tapavam o vão.
- **Saída de emergência:** dá num recuo coberto, **aberto para os fundos** (`building_exterior.gd > emergency_recess`). No desenho do mapa ele abria para o leste; para os fundos mexe bem menos na fachada. A porta continua sendo só objeto de inspeção, no mesmo lugar.
- **Sanitários (térreo e 2º andar):** portas trancadas com aviso, porque o projeto não tem louça. Falta baixar: vaso, pia, espelho, divisória.
- **Porta do pátio (torre de serviço):** trancada com corrente. O chão entre o corrimão e a parede tem uns 58 cm, então o jogador vê e aciona a porta, mas talvez não encoste nela.
- **Portas que invadiam o corredor:** segurança, almoxarifado, técnica, administração e TI abrem para dentro.
- **Outros:** setas da escada, telhado e platibanda até a parede do fundo, 1968 nas duas placas, armação no rack 2B, tela do projetor.
- **Móveis:** 33 peças em `ambientacao.tscn`, só com modelos que o projeto já tinha.
- **Plantas:** parede (térreo e 2º andar) e tablet mostram as salas novas. As plantas de parede do térreo continuam sem copa e almoxarifado, como antes.

**Não mexi:** os extintores altos. O usuário vai decidir pela aba Revisão do mapa.

**Tabela de encaixe do 4.7:** o 4.7 aplica `cenario_editavel.tscn` por `scenes/cenario_ids_40.json`, que guarda a ordem das peças. Quem criar ou tirar peça no código precisa refazer a tabela com `tools/ids_40.gd`, rodado no **Godot 4.0** (o comando está no topo do arquivo). Sem isso, portas e paredes do 4.7 caem no lugar errado; aconteceu aqui e a suíte acusou.

**Validação:** check dos 88 scripts sem erro; suíte `test` completa com código 0 (cinco capítulos, três finais), já com a planta do tablet; checagens novas em `architecture_tests.gd` (portas trancadas, sentido de abertura, janela da copa, recuo, entrada na gerência); medição do prédio antes e depois; capturas das salas que mudaram, olhadas por mim. `ui_capture.gd` ganhou quatro pontos: fundos, pátio, gerência e tela da reunião.

**Não validado:** a planta do tablet na tela (só o teste automático) e a luz assada com as paredes novas. A cena do editor não mostra as peças novas do código até alguém refazer o bake.

---

## 2026-12-23 — Claude — mapa de todos os objetos

**Estado:** commitado na branch local `feat/mapa-objetos`, sem envio ao GitHub. Só no 4.0. **Nenhuma geometria do jogo mudou.** A versão anterior do mapa foi salva em `f11d1c3`, com cópia congelada em `docs/mapa/versoes/2026-12-23-ideia-andares-empilhados.html`. A ideia dos andares empilhados continua sem decisão.

**O que é:** `docs/mapa/mapa.html` ganhou um menu "História | Objetos" (`#objetos` abre direto). Objetos mostra o que existe no jogo hoje: 1.176 objetos em 44 tipos, incluindo rua, subsolo, 3º andar e as cenas que o jogo guarda longe do prédio.
- **Filtro por tipo, não por sala (pedido do usuário):** clicar num tipo oculta ou revela todos dele; "só este" isola e pinta de vermelho através das paredes. Andares, paredes, nomes das salas e nomes dos objetos ligam e desligam à parte. Nomes dos objetos começam desligados para não poluir.
- **Clique num objeto:** nome, tipo, sala, tamanho, altura do piso e se a história usa.
- **Onde falta objeto:** 22 salas, com o que há e o que eu colocaria. Os textos ficam em `LACK`, em `tools/mapa_objetos.py`; o gerador para se a medição deixar de concordar com eles.

**Como refazer:** os mesmos dois comandos do mapa. `map_export.gd` agora exporta também a forma dos modelos, o texto das interações, o nome das portas e o terminal da vigilância, que fica fora do nó do mundo e antes passava batido. `mapa_objetos.py` dá tipo a cada peça e precisa de `numpy`. Um objeto novo sem tipo derruba o gerador com o caminho dele.

**Validação (Edge invisível):** os 324 modelos do jogo estão na lista (o gerador confere); clique simulado, ocultar, revelar, "só este", mostrar e ocultar tudo e filtro da história; as rotas da aba História andadas de novo nas duas abas; `-Mode check` com código 0. Não rodei a suíte `test`, porque o jogo não mudou, nem testei num celular de verdade.

**Achado, não corrigido:** três extintores do térreo estão altos demais, com o topo a 1,96 m (Recepção, Corredor e Sala técnica). O subsolo e o 3º andar não têm nenhum.

**Limites:** corrimão, rodapé, moldura e fachada são juntados por encosto e cor, então a contagem desses tipos é aproximada; começam ocultos. A lista de faltas é minha leitura das salas, não do roteiro.

---

## 2026-12-23 — Claude — mapa em WebGL 3D com duas abas

**Estado:** commitado em `f11d1c3`. Só no 4.0. **Nenhuma geometria do jogo mudou.** Substitui o visual do sketch da entrada abaixo; o Lucas gostou do estilo de desenho, que foi mantido.

**O que é:** `docs/mapa/mapa.html` (dois cliques, sem internet) agora tem perspectiva, abas "Mapa atual" e "Minha ideia" (`#ideia` no endereço abre direto a segunda), modo "Andar por dentro" e o caminho de cada capítulo desenhado na planta. Gerar: `tools/godot.ps1 -Mode mapa`, depois `python tools/mapa_sketch.py`. As rotas ficam em `tools/mapa_rotas.py`.

**Mudança em relação à proposta anterior:** a saída de emergência não ganha mais um corredor. O cap. 4, cena 2, exige que a porta dê direto para a rua (o visor deveria mostrar chuva e mostra luz fluorescente). A sala fechada do térreo vira sanitários e um recuo externo coberto; a porta não sai do lugar nem do quadro da CAM-02. Também entraram: saída para o pátio na torre de serviço, trancada com corrente, e portas do lado oeste abrindo para dentro das salas (hoje abrem no corredor).

**Andares empilhados (pedido do Lucas):** na ideia, o 3º andar fica exatamente em cima do 2º (piso em 8,4 m, recuado 2 m da frente, sem janelas para fora) e o subsolo fica inteiro embaixo do prédio (piso em -6,3 m). Tudo se liga pela torre de serviço, sem salto:
- **3º andar:** o lance extra sobe por trás de uma porta nova no patamar do 2º andar (-8,8; 4,2; -7,8), que é a "porta que não existia" do cap. 3, e chega ao corredor por uma passagem entre o RH e o Arquivo Histórico. O RH perde 1,8 m; Observação e Equipamentos crescem até a fachada.
- **Subsolo:** a porta vai para (-9,3; 0; -9) e três lances descem dentro da torre. São as mesmas salas, encurtadas (o conjunto tinha 40 m e o prédio tem 26 m), mais um Controle de acesso novo entre a escada e o corredor: Laboratório sob a escada principal, Perfis, Servidores, Controle, Manutenção e o Núcleo sob a recepção.
- **Continuam em bolsão de propósito:** corredor repetido, recepção que não existe, CAM-00, as três transmissões e a sala branca. O roteiro pede que sejam impossíveis.

**Se a ideia for aplicada:** `RESEARCH` pode virar (0; 8,4; 0), porque o setor já tem a largura do prédio, mas `ARRIVAL`, `VESTIBULE` e o lance antigo saem. O subsolo precisa de planta nova em `basement.gd`. Mudam junto os portais de `late_chapters.gd`, o início do `chapter_five.gd`, `route()` e `markers()` do `chapter_four.gd` e a posição da `research_portal`. Conferir também a oclusão e as luzes, que hoje contam com os setores a 160 m, e a fachada, que ganha um terceiro volume.

**Validação:** o gerador recusa a ideia se alguma rota dos cinco capítulos fechar, se depender de salto entre andares, se o 3º andar ou o subsolo saírem do contorno do prédio, ou se sobrar sala sem acesso além do depósito trancado; passou. As rotas foram percorridas também com o passo do próprio visualizador, nas duas abas. Nenhuma folha de porta da ideia bate em móvel. Abas, giro, zoom, teclado e "Ir para" exercitados por eventos simulados em Edge headless, sem janela. O cálculo das rotas ignora móveis no caminho; os móveis do subsolo na ideia são só cinco mesas de referência. Não testado: celular real, uso à mão.

**Dá para furar a história? (pergunta do Lucas):** `tools/mapa_trancas.py` copia as trancas de `can_open`, `portal` e `gate_override` e compara as 47 etapas (-1 a 45) com o jogo atual. O gerador recusa a ideia se algum lugar abrir antes ou depois da hora. O teste é pessimista: a rua conta como livre em volta do prédio e o jogador pode cair de qualquer beirada. Ele achou um furo real na versão anterior do mapa: `propose()` apagava a parede ao lado da porta da escada principal, o que abria a escada e o subsolo desde o começo. Corrigido. Resultado: 47 de 47 iguais, e os trechos forçados (15, 25, 33 e 34) passam.

**Sem estas regras, aplicar a ideia fura o roteiro:**
- **Portas que hoje são teletransporte:** `research_portal`, `research_gate` e `basement_portal` viram folhas reais e podem ficar abertas. Precisam fechar sozinhas depois da passagem. Simulado: com elas abertas, o jogador foge do corredor repetido (25) e da validação (33). Em 34, a do 3º andar só abre por dentro; em 25, as duas do setor levam ao corredor repetido.
- **`in_basement`:** a caixa vai de -2 a +10 m. Só trocar `BASE` faz o térreo inteiro contar como subsolo. Limitar a altura.
- **`in_security`:** testa só `y < 1`; a sala de servidores fica embaixo da segurança e contaria como ela. Exigir `y > -1`.
- **`is_main` e `is_service`:** não olham a altura. O laboratório contaria como escada principal (com os passos fantasma do cap. 2); os lances novos, como escada de serviço.
- **`gate_override`:** o lado de dentro é testado com `local.z < 8`; a porta nova fica em x = -1,5.
- **`descent_tick`, `profiles` e o núcleo no `chapter_five.gd`:** usam coordenadas locais da planta antiga.
- **Perseguição do cap. 4:** `route()`, `markers()` e o corte de 60 m partem do setor distante.
- **Portas sem saída:** a emergência continua objeto, nunca porta; a do pátio fica sempre trancada, porque a rua é livre desde o começo.
- **Texto:** o objetivo do cap. 3 fala em "galeria a meia altura"; a porta passa para o patamar do 2º andar.

**Mobiliar (o Lucas pediu para anotar, não fazer agora):** as salas criadas pela ideia não podem ficar vazias. O mapa lista cada uma em laranja (itens 15 a 18), com o que o projeto já tem e o que falta baixar.
- **Controle de acesso do subsolo:** não é sala do roteiro. Serve de posto de identificação e recebe a placa do Projeto MÍMESIS. Só decoração, sem item interativo.
- **Falta baixar:** cafeteira, garrafa térmica, copos, bebedouro, vaso, pia, espelho, divisória, papeleira, balde e carrinho de limpeza. Conferir licença e peso antes. A época é 2006–2008, num prédio abandonado.

**Pendente:** o Lucas decidir se a ideia vai para o jogo; depois, os móveis acima e a revisão de objetos.

---

## 2026-12-23 — Claude — sketch do mapa em falso 3D e testes em segundo plano

**Estado:** não commitado. Só no 4.0; o worktree do 4.7 não foi tocado. **Nenhuma geometria do jogo mudou.**

**Mapa:** `docs/mapa/mapa.html` abre em qualquer navegador, sem internet. Mostra o prédio medido do jogo montado (código + `cenario_editavel.tscn`), com 12 incoerências numeradas e um botão "Proposta" com as trocas em azul. Para refazer: `tools/godot.ps1 -Mode mapa` e depois `python tools/mapa_sketch.py`. A proposta fica em `propose()` e os textos em `ISSUES`, no mesmo arquivo; o visual fica em `tools/mapa_modelo.html`. O `mapa.html` é gerado: não editar à mão.

**Principais achados:** três salas sem porta (24 m² no térreo, 32 e 19 m² no 2º andar, a última com duas janelas); saída de emergência que dá numa delas; porta do subsolo encostada no almoxarifado; janelas centrais da frente do 2º andar cortadas pela divisória em x = ±1,6; setas da escada principal invertidas; telhado 2 m além da parede do fundo; 1968 e 1978 na mesma fachada.

**Pendente:** o Lucas aprovar ou mudar a proposta antes de alguém mexer no cenário. Depois disso, a revisão de objetos (altura, posição, molduras sem janela). A escadaria do subsolo tem teto alto que não caberia sob o lance novo sem baixar.

**Testes em segundo plano:** a pedido do Lucas, `test`, `shadows`, `export` e `mapa` rodam numa área de trabalho invisível do Windows (`tools/segundo-plano.ps1`), sem som e com prioridade baixa. A regra está em `AGENTS.md`. Os logs ficam em `.local/godot--*.log`. No modo `mapa`, 159 amostras com o Godot aberto: nenhuma janela visível e nenhum roubo de foco.

**Validação:** suíte `test` invisível com código 0 e os 11 marcadores `_OK` em 227 s; 1.020 amostras sem janela e sem foco. Segue o `Parse JSON failed` já registrado em 2026-12-04, não investigado. Sintaxe dos 88 scripts com `--check-only` direto no Godot 4.0, sem falha. O sketch foi conferido por capturas em navegador headless; arrastar, zoom e celular real não foram testados à mão. Os modos `shadows` e `export` não foram executados depois da troca.

---

## 2026-12-04 — Claude — quais configurações pedem reinício (nenhuma) e sombra do cenário ao religar

**Estado:** commitado no 4.0 e no 4.7.

**Verificação:** um script temporário trocou cada configuração no meio do jogo pelo caminho real (`main.update_setting`), conferiu o efeito, voltou ao valor anterior e conferiu de novo. Resultado no 4.0 e no 4.7: **nenhuma pede reinício.** Com efeito medido: sensibilidade, inverter Y, oclusão de lâmpadas, sombra do cenário, oclusão por parede, alcance da sombra, folga do cone, alcance dos objetos, Hz e resolução do CCTV, luz assada (0 → 3 LightmapGI → 0), escala 3D, resolução da sombra (4.0), sombra das lâmpadas e qualidade dos objetos (4.7). Sem leitura de volta no Godot, conferidas só no código: filtro de sombra (`RenderingServer.*_soft_shadow_filter_set_quality`), sombra da lua (`directional_shadow_atlas_set_size`) e o filtro de imagem (o perfil já estava em "anime"). Tela cheia também é aplicada na hora (`window_set_mode`); não foi trocada no teste para não mexer na janela.

**Bug achado:** "Sombra do cenário" desligada e religada deixava 386 peças, feitas para não projetar sombra, projetando até fechar o jogo (615 → 229 malhas sem sombra). `light_culling.gd > set_static_shadows` agora guarda `sombra_original` em meta antes de desligar e a devolve ao religar. Medido no 4.0 com e sem a correção: 615 → 615 contra 615 → 229.

**Observação:** o teste grava `settings.cfg` pelo caminho real; o arquivo do Lucas (`.local/AppData/.../settings.cfg`) foi salvo antes e restaurado depois.

---

## 2026-12-04 — Claude — fechar a porta não some mais com a sala antes da hora

**Estado:** commitado no 4.0 e no 4.7.

**Sintoma (Lucas):** ao fechar uma porta, os objetos da sala sumiam antes de a folha chegar.

**Causa:** `door.gd > set_open(false)` religava o occluder da folha fechada no início da animação de 0,35 s. Com isso, a oclusão escondia a sala com a porta ainda entreaberta. `light_culling.gd > update_doorways` também devolvia na hora o alcance (`prop_range`) dos objetos perto do vão.

**Correção:** ao fechar, o occluder só volta depois que a animação termina; ao abrir, continua saindo na hora. Em `light_culling.gd`, uma porta com `moving` conta como aberta nos três pontos que liam `is_open`: a liberação do vão, a assinatura das portas e o ponto de amostragem das lâmpadas pelo vão. `collaboration_tests.gd` ganhou duas checagens: sem occluder durante o fechamento e com occluder depois dele.

**Não validado:** não foi conferido a olho no jogo.

---

## 2026-12-04 — Claude — grão de filme e tecla F2 removidos

**Estado:** não commitado. Mesma mudança no 4.0 e no 4.7.

A pedido do Lucas, o grão de filme saiu do jogo:
- apagados `film_grain.gdshader` e, no 4.7, o `.uid`;
- `main.gd` não adiciona mais o retângulo do grão e perdeu o ramo `KEY_F2`, que só ligava e desligava esse efeito;
- o README parou de citar o F2.

A camada `crt_overlay_layer` (camada 8) ficou vazia de propósito: `endings.gd` e `late_chapters.gd` ainda a escondem e mostram no final C, e `late_chapters_tests.gd` confere isso. Ela pode sair junto com essas três referências.

O `main.gd` dos dois worktrees já tinha edição não commitada de outra sessão. Mexi só no bloco do overlay e no ramo do F2. `docs/BUILDING_LAYOUT.md` menciona o grão numa captura antiga e ficou como está.

**Não testado:** o Lucas pediu para não rodar e vai testar ele mesmo.

---

## 2026-12-04 — Claude — Filtros de imagem (Qualidade de luz > Filtros)

**Estado:** não commitado. Mesmos arquivos no 4.0 (`feat/primeiro-ato-completo`) e no 4.7 (`feat/godot-4.7`). A única diferença é a lista do "Restaurar padrões" em `chapter_ui.gd`, que no 4.7 já tinha chaves próprias (`sombra_luzes`, `sombra_lua`, `qualidade_objetos`). No 4.7 entram também `screen_filters.gd.uid` e `anime_compositing.gdshader.uid`.

**O que é:** nova seção "— FILTROS" no fim de Configurações > Qualidade de luz, com botões "Nenhum (padrão)" e "Anime — composição". A escolha é a chave `filtro` em `user://settings.cfg` (padrão `"nenhum"`) e entra em "Restaurar padrões".

**Como funciona:** `screen_filters.gd`, criado em `chapter_world.gd` logo depois do `WorldEnvironment` (`world.filters`) e aplicado por `game_settings.gd`. Na primeira troca ele guarda os valores originais do `Environment` que algum filtro mexe (`PROPRIEDADES`) e os restaura antes de aplicar outro filtro. "Nenhum" devolve exatamente o visual de terror de antes. Para adicionar um filtro: uma entrada em `NOMES` e um ramo em `aplicar()`.

**Filtro Anime (versão para terror):** parte da composição (撮影) das três referências do Lucas (cenas de anime, exterior e tribunal), mas escurece em vez de clarear. Tudo é nativo, exceto o passe de tela:
- `adjustment`: brilho 0.85, contraste 1.0, saturação 1.05. O preto levantado das referências saiu;
- glow como difusão contida (limiar 0.8, intensidade 0.55, mistura em tela);
- névoa de profundidade quase preta (cor 0.09/0.08/0.07, densidade 0.02): o que está longe afunda no escuro, o inverso da névoa clara das referências;
- tonemap filmic;
- profundidade de campo na câmera do jogador (`CameraAttributesPractical`), na escala do corredor principal (20 m). O desfoque começa a 4,5 m e fica cheio por volta de 24,5 m, o fundo do corredor visto da recepção. As câmeras do CCTV não recebem desfoque;
- `anime_compositing.gdshader` na camada 7, abaixo do grão (8) e do HUD (10+). Faz a aberração cromática radial (`aberration` 0.0016, cerca de 2 px no canto em 1280 e nula no centro), um véu mínimo no topo e o pé da tela escurecido.

O sombreamento chapado dos personagens (cel shading) é material, não filtro, e ficou de fora.

**Calibragem, na ordem em que o Lucas pediu:**
1. Névoa clara a 0.35 de energia e densidade 0.018 virava véu cinza no prédio escuro. Baixei para 0.1 e 0.01.
2. Transição do desfoque de 4 m para 16 m: borrava as portas cedo demais.
3. Transição de 16 m para 20 m, terminando no fim do corredor.
4. "Muito claro pra terror": troquei por preto sem levantar e névoa escura. Medido com a cena congelada (o pisca das lâmpadas do corredor muda a luminância entre capturas e invalida a comparação solta), o filtro fica em 91% da luminância média do jogo sem filtro. Antes dessa mudança dava 100%.
5. "Quase não vejo a aberração": a versão anterior não tinha aberração nenhuma. A única do jogo era a do tubo CRT. Foi criada com 0.008.
6. "Suavize a aberração e comece o desfoque 50% mais longe": aberração de 0.008 para 0.005; início do desfoque de 3 m para 4,5 m, mantendo a transição de 20 m.
7. "Aberração a ~2 px no canto, desfoque com menos força final": aberração 0.0016; `dof_blur_amount` de 0.08 para 0.05. **Não testado**: o Lucas pediu para não rodar e vai testar ele mesmo.

**Validado:** em execução, `aplicar("anime")` liga ajuste, glow 0.72, névoa, DOF e degradê; `aplicar("nenhum")` volta glow para 1.10 e desliga o resto. Capturas da recepção com e sem filtro e da tela de configurações, conferidas por mim. `tools/godot.ps1 -Mode check` com código 0. `-Mode test` com código 0 e os 11 marcadores `_OK`. Na mesma saída aparece `ERROR: Parse JSON failed. Error at line 0: Expected key`. Não investiguei a origem. O filtro não lê JSON, e o working tree tem trabalho em andamento de outra sessão (modelo da criatura, `shadow_map.gd`).

**Validado no 4.7 (Godot 4.7.2):** a mesma sonda dá os mesmos valores ao ligar e desligar. Capturas da recepção e da tela, conferidas por mim. A névoa no fundo do corredor sai um pouco mais densa que no 4.0, mas ainda lê como neblina. `-Mode check` com código 0, e ele gerou os dois `.uid`. `-Mode test` com código 0 e os 11 marcadores `_OK`. A saída também traz 55 linhas `Condition "p_image.is_null() || p_image->is_empty()"`, 5 `Condition "p_name.is_empty()"` e o mesmo `Parse JSON failed` do 4.0. Não investiguei. O filtro não cria imagem, não usa nome vazio e não lê JSON.

**Não validado:** olhei só a recepção. Exterior, subsolo, terminal e o Mêmesis (o glow mais baixo pode acender mais a franja dele) não foram conferidos com o filtro ligado. Não medi o custo do DOF em fps.
## 2026-12-03 (2) — Claude — revisão de posição dos assets do mapa

**Estado:** aplicado em `feat/primeiro-ato-completo`, **não commitado** (junto com a HUD da entrada abaixo).

**Ferramentas novas:** `prop_audit.gd` (`-- --smoke-test --prop-audit`) mede cada instância de modelo importado no mundo montado. Ela aponta peça flutuando ou enterrada, atravessando parede, invadindo outro objeto ou no vão de porta, e grava `.local/prop-audit.md`. `ui_capture.gd > rooms` (`--room-capture`) grava um quadro por cômodo (`.local/room-*.png`, 28 cômodos do prédio e dos setores).

**Corrigido:**
- Cópias manuais em `cenario_editavel.tscn` (feitas com Ctrl+D): as duas estantes duplicadas na segurança estavam 47 cm dentro da parede da recepção e foram encostadas nela, com os livros. O vaso duplicado flutuava a 1,17 m dentro da parede e foi para o canto da recepção junto à janela; os outros dois cantos já tinham gaveteiro e cabideiro copiados.
- Duplicatas Kenney (lixeira da segurança, três caixas da técnica, caixa aberta da segurança): ficavam uma dentro da outra com as versões fotográficas de `ambientacao.tscn` e saíram de `chapter_world.gd`.
- Exterior: os arbustos da fundação atravessavam a fachada (x 8,45 → 8,8, `set_dressing.gd`); a lixeira externa estava dentro de um arbusto e foi para (7,9; 17,4), com a colisão; os pinheiros atravessavam a grade (x ±28 → ±26,6).
- Segurança: a cadeira do operador estava solta no meio da sala, a 2 m do console. Agora fica afastada da mesa e virada para ela (`ambientacao.tscn`). O ocupante do cap. 4, o Henrique da gravação D e o giro da cadeira acompanham a nova posição.
- Setores: na sala da CAM-00, a mesa e a luminária bloqueavam a porta de saída e foram para o canto noroeste. A CAM-07, a CAM-00 e o quadro do 3º andar se afastaram da parede. A recepção reproduzida ganhou o banco e o vaso da real.

**Resultado da auditoria:** 33 de 281 marcações restantes, todas esperadas: livros nas prateleiras (a estante não tem colisão nas tábuas), a cadeira duplicada que só a CCTV vê e o quadro de força embutido na parede.

**Validação:** `-Mode check` e `-Mode test` com código 0 e 11 marcadores. Conferi as capturas dos cômodos depois das mudanças.

**Não feito / para decidir:** o brilho da luminária de mesa da segurança vira um disco laranja enorme se a câmera encostar nele (efeito do colega, não mexi). Também não revisei o cenário de longe, além da grade (prédios da rua).

---

## 2026-12-03 — Claude — HUD de jogo, documentos legíveis e menu principal

**Estado:** aplicado em `feat/primeiro-ato-completo` (4.0), **não commitado**. Não aplicado na `feat/godot-4.7`.

**Bug relatado (documento sem texto):** o painel modal ganhou uma rolagem externa, e `text_body`, o diário, a bolsa e a planta de parede tinham uma rolagem própria dentro dela. No Godot 4.0, a interna colapsava para altura zero, e o título aparecia sem o texto. Agora a coluna recebe a altura visível a cada quadro (`chapter_ui._process`), `text_body` não cria rolagem aninhada e a planta tem altura mínima.

**Interface (`ui_style.gd`, `chapter_ui.gd`):** tema próprio com Bahnschrift (`SystemFont`, sem download), Courier New nos documentos e acento âmbar. HUD: relógio/zona/lanterna no canto direito; aviso de cena e de objetivo que aparece e some (`show_banner`, `replay_objective`); tecla E desenhada sob a mira; legenda de cinema com o falante em âmbar (`caption_bbcode`); vinheta; atalhos em teclas no início do turno. Documentos viram folha de papel datilografada. A pausa virou menu lateral (com diário e "Menu principal"). Os botões ficam alinhados à esquerda. Os nomes públicos (`hint`, `subtitle`, `panel`, `column`, `modal`, `paused`…) não mudaram. O aviso de interação deixou de usar `hud_minimal.tscn` (segue só na demo do F1). O tablet esconde a HUD do turno enquanto está aberto.

**Menu principal (`main_menu.gd`, `main.gd`):** abre sobre o estacionamento na chuva, com Novo turno (abertura + objetivo), Continuar, Capítulos 1–5 (usa `late.pular_para`), Configurações (o botão "Continuar" das telas de configuração vira "Voltar ao menu" via `ui.resume_override`) e Sair. Não aparece com `--smoke-test`, `--export-scene`, `--map-shadows` nem `--capitulo=N`. O `Jogar.cmd` deixou de perguntar o capítulo (o menu faz isso); `godot.ps1 -Capitulo N` continua.

**Armadilha encontrada:** `await preload(...).new().run()` num RefCounted temporário morre no primeiro `await` no Godot 4.0. O teste fica esperando para sempre, sem erro. Guarde a instância numa variável.

**Validação:** capturas `--ui-capture` (`.local/ui-*.png`, novo `ui_capture.gd`) conferidas por mim: menu, capítulos, configurações pelo menu, HUD, documento, diário, bolsa, pausa, configurações e tablet. `-Mode check` (código 0) e `-Mode test` (código 0, os 11 marcadores).

**Não validado:** jogar com mouse e teclado (foco dos botões, Esc no menu, troca de resolução), legibilidade em monitores menores que 1280×720 e no 4.7. No título "CONFIGURAÇÕES" com a fonte encorpada, o til do Õ pareceu sumir na captura; vale conferir a olho.

---

## 2026-12-01 — Claude — subsolo medido; terminal da segurança mais barato

**Estado:** commitado no 4.0 e no 4.7.

**Lentidão relatada depois do subsolo:** o G-Helper estava no modo Silencioso. Com o processador limitado, a GPU ficava em 2% de uso e o jogo inteiro caía para 25–45 fps, com ou sem subsolo. No modo normal, o 4.7 fica a 4,2 ms (limite de 240 fps) no prédio, no subsolo e depois de voltar. Uma reprodução do capítulo 5 inteiro (quadro, perfis, transmissões, simulação, arquivo original, terminal do laboratório) não deixa SubViewport nem luz extra ligados depois da volta. O subsolo desenha de 40 a 250 objetos, contra cerca de 1000 no prédio; não precisou de mudança.

**Terminal da segurança aberto:** as duas miniaturas não selecionadas eram `UPDATE_ALWAYS`, ou seja, duas passadas 3D completas com sombras por quadro, além do feed principal. Agora atualizam em revezamento, uma por quadro, cada uma na taxa do CCTV (`feed_hz`), com as três de uma vez ao abrir (`huds/security_console.gd`). `light_culling.gd` passou a contar a lente pela flag `lentes_ativas`, e não mais pelo modo do viewport. Antes disso, uma lente em `UPDATE_ONCE` sairia da lista e as luzes da miniatura apagariam. Medido com o terminal aberto: 4.7 de 11,1 para 4,0 ms; 4.0 em 6,2 ms (igual ao prédio).

**Não validado:** a fluidez visual das miniaturas a 6 Hz não foi conferida a olho.

---

## 2026-12-01 — Claude — Jogar.cmd começa direto em um capítulo

**Estado:** commitado no 4.0 (`feat/primeiro-ato-completo`) e no 4.7 (`feat/godot-4.7`), mesmos arquivos.

O `Jogar.cmd` agora mostra um menu de 1 a 5 (padrão 1 após 10 s). Ele passa `-Capitulo N` ao `tools/godot.ps1`, que repassa `-- --capitulo=N` ao jogo. Em `late_chapters.gd`, `setup()` lê o argumento e `pular_para(N)` chama o `begin()` do capítulo: 2 (segundo andar; antes teleporta para a segurança, onde o cap. 1 termina), 3 (setor de pesquisa sem registro), 4 (pesquisa / recepção falsa) e 5 (subsolo e simulação). Não há flags dos capítulos anteriores, então escolhas antigas (ramal 000, porta de emergência etc.) contam como não feitas.

**Validação:** headless, `--capitulo=2..5`, com o log `CAPITULO_INICIAL`: estágios 9/19/28/37 e posição correta. Não foi testado jogando pelo menu.

---

## 2026-11-30 — Claude — capítulos 3, 4 e 5, mapa dos setores e finais

**Estado:** commitado em `feat/capitulos-3-5` e mesclado em `feat/primeiro-ato-completo` sobre os 39 commits de renderização/launcher do colega. Validado no Godot 4.0.stable desta máquina.

**Fonte:** os roteiros que o Lucas trouxe de outra conversa (`Downloads/Nightshift`) foram copiados para `docs/narrative/` (LORE, CHAPTER_03–05, ENDINGS), `docs/testing/` e `docs/audit/`. O que foi implementado, as decisões e os limites estão em `docs/CHAPTERS_3_5.md`; o README ganhou a seção dos capítulos 3–5.

**Mapa:** pavimento sem registro, corredor repetido, recepção reproduzida, subsolo, sala da CAM-00, três salas de transmissão e sala branca são gerados por código (`research_floor.gd`, `basement.gd`, `sector_kit.gd`) em bolsões fechados a 160 m do terreno, ligados por portas de transição. Não houve mudança na fachada, em `cenario_editavel.tscn` nem nas plantas dos dois pisos. Há duas peças novas no prédio real: o fechamento de concreto com porta na ponta norte da galeria a meia altura da escada de serviço (só a partir do estágio 20) e a porta "SUBSOLO" na face oeste da parede do almoxarifado, dentro da escada de serviço (trancada desde o capítulo 1). `aged_architecture.gdshader` só aplica fachada com `|x| < 60` (sem efeito no prédio).

**Lógica:** `late_chapters.gd` (roteador), `chapter_three/four/five.gd`, `endings.gd`, `late_ui.gd`, `late_data.gd`. Estágios 19–45; `SAVE_VERSION` continua 1 (somente campos novos em `flags`), e `read_checkpoint` aceita até 45. Alterados: `chapter.gd`, `chapter_ui.gd`, `chapter_world.gd` (setores, `emergency_root`, `is_outdoors`), `computer.gd` e `security_console.gd` (CAM-06/07/08/00, `step_camera`, ações contextuais, gravação aninhada), `recording_player.gd`, `hud_tablet.gd`, `live_floor_map.gd`, `inventory.gd`, `main.gd` (`chapter.late.setup()`).

**Validação executada:** `tools/godot.ps1 -Mode check` (código 0) e `-Mode test` (código 0), com os 11 marcadores: os 10 anteriores e `LATE_CHAPTERS_TEST_OK`. Logs: `.local/c35-final-check.log`, `.local/c35-final-test.log`. Capturas: `.local/chapter3-*.png`, `chapter4-*.png`, `chapter5-*.png`, `ending-a.png`, `ending-c.png`. Conferi pessoalmente as do loop, das transmissões e dos perfis. As demais não foram inspecionadas. Para iterar só nos capítulos novos: `Godot_v4.0-stable_win64_console.exe --disable-render-loop --path game -- --smoke-test --late-only` (prepara o estado do fim do capítulo 2 e roda `late_chapters_tests.gd`).

**Correções feitas durante a validação:** o reset dos finais religava o subsolo durante o apagão do capítulo 1 (pego pelo teste antigo). O portal do 3º andar ficava visível antes do capítulo 3. Um `match` com `if` em linha no ramo engolia o ramo seguinte no Godot 4.0; troquei por blocos. A costura do corredor repetido deixava o jogador encostado na porta de trás. `exploration_tests.gd > cross_door` agora mantém a tecla pressionada a cada quadro. Foi a única mudança em teste de outro agente: o caso "stores" falhou uma vez por perda de foco da janela, e a geometria do almoxarifado não foi tocada.

**Pendente / para o próximo agente:**
1. Playtest manual dos três capítulos: ritmo, legibilidade de placas e monitores, enquadramento das CAM-06/07/08/00, disfarce da costura do loop (névoa), sustos e duração real (alvo 35–45 min cada).
2. Opção de "redução de flashes" pedida no roteiro (ainda não existe nas configurações).
3. Vozes continuam só legendadas; sussurro e ecos usam a estática posicional existente.
4. Final B usa o próprio jogador, sem lanterna, como novo operador.
5. Exportação de release não testada.
6. Após a mesclagem: conferir em jogo os setores com a oclusão e o culling de luzes novos do colega.
## 2026-11-28 — Claude — Sombra assada no lugar errado: fatia trocada entre peças

Relato: "sombra no lugar errado" com a luz assada ligada. Duas causas, as duas
no reapontamento do mapa (`baked_light.gd`), nenhuma no bake:

1. **Fatia trocada em ponto compartilhado.** O índice era só a posição. Onde
   várias peças dividem o ponto, o exportador contava todas (inclusive modelo
   importado) e o jogo pulava a importada *antes* de consumir a fila — a caixa
   seguinte pegava a fatia dela e mostrava a sombra de outra peça. Medido: 55
   pontos com peças de tamanhos diferentes, 429 peças em risco. Agora a chave é
   posição **e tamanho no mundo** (`scene_export.medida`), e a fila é consumida
   antes de filtrar.
2. **Aplicado cedo demais.** Com a opção salva ligada, o mapa era montado na
   abertura, antes da última etiquetagem (quadro 600): o térreo casava 637 de
   1859 e a área externa nenhuma. Agora o pedido espera `tag_ticks` passar de
   `RETAG_AT`.

O índice foi regravado pelo exportador sem reassar: a ordem saiu idêntica nas
3559 entradas, então o bake continua válido. Resultado: 1754 malhas casadas
(térreo 812, 2º andar 219, externa 723), aplicado sozinho na abertura.

**Validado:** contagens, ordem do índice, `check` limpo, capturas em recepção,
segurança, 2º andar e calçada sem sombra fora do lugar (`.local/assada2-cmp.png`).
**Não validado:** o ponto exato onde o relato viu a sombra — não foi informado.

## 2026-11-28 — Claude — Luz assada por parte, lua mais barata e escrita só quando muda

### Lua: 2 cascatas até 40 m

A sombra direcional é redesenhada todo quadro, e o Godot 4.0 não tem taxa de
atualização por luz — 10 Hz não é possível. O que dá para reduzir é o tamanho
de cada redesenho. Medido na calçada:

| lua | fps | CPU render | GPU | draw calls |
|---|---|---|---|---|
| 4 cascatas, 100 m (antes) | 77 | 10,8 ms | 4,4 ms | 9282 |
| **2 cascatas, 40 m (agora)** | **86** | **9,4 ms** | **4,0 ms** | **6940** |
| sem sombra | 94 | 8,6 ms | 3,4 ms | 5353 |

Capturas na calçada, no estacionamento e na recepção não mostram diferença
(`.local/lua-cmp-*.png`). Restringir `light_cull_mask` da lua à camada externa
não tirou nenhum draw call: no 4.0 a máscara não filtra quem projeta sombra.

### Escrita só quando muda

- `lighting_fixture.gd` / `authored_fixture.gd`: o material da luminária era
  reescrito todo quadro; agora só quando força ou cor mudam.
- `chapter_world.gd`: o pisca do corredor só escreve na virada da batida ou da
  energia (antes: energia das salas e `visible` do corredor todo quadro).
- `cast_shadows.gd`: sombra falsa da lanterna recalculada a 15 Hz.

### Luz assada em três partes

`scene_export.gd` grava `terreo`, `andar2` e `externa` separados, cada um com
o seu `LightmapGI` (qualidade alta, 3 saltos, atlas até 4096). A malha vai
para a parte pela camada (`EXTERIOR_LAYER`, depois `UPPER_LAYER`); a luz pela
posição. `baked_light.gd` monta um `LightmapGI` por parte; o da área externa
não segue a energia do prédio. A caixa unitária escalada volta ao tamanho real
(`caixa_real`) no bake e no jogo: a UV2 da unitária dava a mesma área do atlas
a toda face, e o bake não via o tamanho real.

**O bake derrubava o driver da NVIDIA** (evento 153 do `nvlddmkm`, TDR: um
despacho de GPU passou de 2 s). Resolvido em `project.godot` com
`lightmapping/bake_performance/region_size=128`, `max_rays_per_pass=8` e
`max_rays_per_probe_pass=16`: pedaços menores, mesma qualidade. Tempos:
térreo ~16 min, 2º andar <1 min, externa ~31 min. A primeira queda levou junto
outra janela do editor que estava aberta.

Resultado medido em jogo: **1781 de 3559 malhas** recebem o mapa (térreo
817/1859, 2º andar 221/247, externa 743/1453; o resto é modelo importado sem
UV2). **Mas o mapa continua fraco.** Brilho médio da imagem sem → com luz
assada: recepção 12,5→13,3, corredor 4,9→4,9, 2º andar 24,9→24,5, calçada
19,3→20,2, estacionamento 17,5→17,7. Qualidade alta e 3 saltos não mudaram o
quadro do bake antigo. Causas prováveis, não verificadas: energia das lâmpadas
baixa (0,3–0,9) e materiais com `uv2_triplanar`.

Os arquivos `predio.*` do bake único antigo foram removidos.

**Validado:** as medições acima; `check` limpo; suítes OK (o "Parse JSON
failed" depois do capítulo 2 não vem destas mudanças). **Não validado:** jogar
em tela com a lanterna a 15 Hz; a causa da luz assada fraca.

## 2026-11-27 — Claude — criatura do Tripo: esqueleto, manto que some e olhos acesos

Três pedidos do Lucas, todos no terceiro vulto: esqueleto da cintura para cima, manto desaparecendo da cintura para o chão, e olhos brilhando.

### Esqueleto, criado do zero

A malha do Tripo não tem osso nenhum. O rig foi gerado fora do projeto (`scratchpad/prep/riggar.mjs`, **temporário**) com dez ossos: quadril, tronco, peito, cabeça, e ombro/braço/antebraço dos dois lados. Pesos por distância ao **segmento** de cada osso, não ao ponto — por ponto, um vértice no meio do antebraço fica equidistante do cotovelo e da mão e recebe peso errado.

As alturas não foram chutadas: fatiei a malha e medi. Braços em y 1,70–1,80 indo até ±0,92; cabeça em 2,0; cintura em 1,30, onde o manto começa a abrir. Abaixo da cintura há um osso só, com o manto inteiro preso nele — some na transparência, e articular o que não se vê é trabalho jogado fora.

**A malha também foi girada +90° em Y.** Ela olhava para **+X**, e o Godot espera **−Z**: do jeito que estava, `look_at` a deixava de lado e ela andaria de perfil. Isso só apareceu porque a fatia por altura mostrou o maior vão em Z, não em X.

**Validado:** em three.js, dobrar `braco_dir` 40° e torcer o tronco 18° move a mão 0,41 e o capuz 0,02, e deixa a barra da saia em **exatamente 0**. Quatro poses renderizadas sem estiramento. No Godot, 10 ossos encontrados e pés em y=0.

### O manto que some — e o bug que custou quatro execuções

`shaders/memesis_malha.gdshader`, novo. Alfa por altura do vértice, com desfiamento por ruído em tiras verticais.

**`depth_prepass_alpha` faz o Godot 4.0 IGNORAR o ALPHA por completo.** Com ele, dava para zerar o alfa do corpo inteiro e a criatura continuava sólida na tela. Trocado por `depth_draw_opaque`, funciona. Se o manto voltar a ficar sólido, olhe o `render_mode` antes de qualquer outra coisa.

**Como quase me enganei, e isto é o mais útil daqui:** montei um par de controle (um quadro com desvanecimento, outro sem) e medi diferença de brilho de ~21% na barra. Concluí que funcionava e que só estava difícil de ver no escuro. **Era falso.** A criatura tem balanço procedural, então os braços estavam em posições diferentes entre os dois quadros — eu estava medindo a animação, não o alfa. O que desmascarou foi um teste que não depende de comparação fina: forçar alfa zero no corpo todo e exigir que ele **suma**. Não sumiu. Com um efeito sutil sobre fundo escuro, só vale teste de resultado extremo.

Dois outros tropeços na captura: a janela do Godot nasce atrás e o jogo cai para **1 fps**, então quadros seguidos saem idênticos (quadro velho) — precisa de `window_move_to_foreground()`; e o jogo **pausa sozinho** ao perder foco, e os primeiros quadros saíram com o menu PAUSADO.

**Sombra desligada na malha, de propósito:** o passe de sombra ignora o alfa, então a criatura projetava no chão a silhueta inteira e sólida — virava uma poça preta nos pés, justamente a metade que ela não tem mais.

### Olhos

Reaproveitam `shaders/memesis_olhos.gdshader`, o mesmo dos vultos de névoa, em dois quads presos por `BoneAttachment3D` ao osso da cabeça — acompanham quando ela se inclina. Não reaproveitei `memesis_olhos.gd`: aquele script faz o par orbitar o eixo para sempre encarar o observador, o que faz sentido num cilindro de névoa sem frente, e nenhum num rosto dentro de um capuz.

### Dois defeitos que o Lucas viu e eu não

**Via-se o INTERIOR do manto da cintura para cima.** O material entra na fila de transparentes assim que escreve ALPHA, e ali não há ordenação por pixel: com `cull_disabled`, as faces de trás desenhavam por cima das da frente e o manto aparecia virado do avesso. Trocado para `cull_back`. O `.glb` vinha marcado doubleSided e isso agora é descartado de propósito; o preço é que farrapo de face única some de um dos lados.

**As brasas acendiam 8,5 cm ABAIXO dos olhos pintados.** Eu tinha escolhido a posição no olho. Medi direito: varri a textura atrás dos texels claros e quentes dentro do capuz e li a posição 3D dos vértices que caem neles — **y 2,025, z −0,155, x ±0,040**, com o osso da cabeça em y 2,02. O valor certo de altura era +0,005 e eu tinha posto −0,08. Quando a textura já traz o traçado do rosto, dá para **medir** onde o olho fica em vez de arbitrar.

De quebra, errei a constante na primeira correção: `OLHO_SEPARACAO` é multiplicada por −1 e +1, não por ±0,5 como no `memesis_olhos.gd`, então é meia-distância. Pus 0,080 (a distância total medida) e teria dobrado o vão.

**Validado:** no jogo, de frente as brasas caem no rosto; de costas e de lado a silhueta é sólida, sem interior aparecendo; o manto continua sumindo antes do chão. `-Mode check` limpo.

### Estado


**Validado:** `-Mode check` limpo; no jogo, 10 ossos, olhos montados, manto desaparecendo antes do chão, criatura sem sombra sólida. Entre 29 e 82 fps conforme a janela esteja atrás ou à frente — **nenhum desses números serve como medida de desempenho**, é build de depuração com captura de quadro.

**Não validado:** a ronda em movimento (só capturei quadros parados) e o comportamento no interior, que é onde o projeto já estava apertado. Também não vi como o manto transparente se comporta contra parede clara — todos os testes foram no exterior noturno.

**Andaime desfeito:** `_demo_criatura.gd`, `_check_mat.gd` e a entrada de autoload em `project.godot` foram removidos; `git status` do `project.godot` está vazio.

---

## 2026-11-27 — Claude — Mêmesis de malha trocado por um modelo do Tripo

**O que aconteceu, na ordem:** o Lucas mandou remover a criatura de malha e o gerador `tools/webgpu-fog`, mantendo só os dois vultos volumétricos. Feito. Em seguida ele trouxe um `.glb` do Tripo para **substituir** a criatura removida, e ela voltou — com malha nova e script adaptado. O gerador continua apagado.

### A malha nova

Veio de `tripo_pbr_model_...meshopt.glb` (4,6 MB) na pasta Downloads. **Não dava para importar como estava:** o arquivo declara `EXT_meshopt_compression` e `KHR_mesh_quantization` como obrigatórias, e o Godot 4.0 não lê nenhuma das duas. Não é ajuste de importação, é formato que o motor não entende.

Preparo feito fora do projeto, com `@gltf-transform` e `meshoptimizer`:

| | antes | depois |
|---|---|---|
| triângulos | 374.839 | **24.997** (−93,3%) |
| vértices | 221.707 | 24.305 |
| compressão | meshopt + quantização | nenhuma |
| arquivo | 4,63 MB | 1,19 MB |
| altura | 0,98 un. | **2,2 m** |

A redução de 93% não comeu a silhueta — conferi lado a lado no visor antes de instalar; capuz, manto e farrapos continuam legíveis, inclusive de perfil. As texturas foram reduzidas para 1024 e o Godot extraiu o conjunto PBR completo: `criatura_Color`, `criatura_NormalGL` e `criatura_ORM`, todas em `assets/models/`.

**Armadilha do preparo, que custou uma rodada:** o escritor do gltf-transform **re-comprime em meshopt na saída** se a extensão continuar anexada ao documento — ou seja, o arquivo volta exatamente tão ilegível quanto entrou. Tem de rodar `dequantize()` e depois dar `dispose()` em `EXT_meshopt_compression` e `KHR_mesh_quantization` antes de escrever. O script de preparo ficou em `scratchpad/prep/preparar.mjs`, que é **temporário**; se for trocar a malha de novo, vale guardar.

### O que ele não faz

**Não tem esqueleto nem animação.** `rondar()` move o nó pelas salas, mas sem ciclo de caminhada — os braços ficam abertos e parados, ele desliza. Isso está escrito no cabeçalho do script. Os vultos de névoa também deslizam, então não destoa, mas não é a passada que a malha antiga tentava ter.

### Código

`game/scripts/memesis_malha.gd` reescrito a partir da versão que estava no git. Duas diferenças que importam:

- **Sem `corpo.scale = Vector3.ONE * ALTURA`.** A malha já sai do preparo em metros; multiplicar de novo dava um vulto de 5 m.
- **A origem do `.glb` fica no centro, não nos pés.** Em vez de cravar metade da altura, o script mede a caixa das malhas filhas e levanta por ela, então continua certo se a malha for trocada.

Restaurados: `figure_mesh` em `chapter_world.gd`, os itens 3/4/5 do menu F5 em `main.gd`, a entrada em `light_culling.gd` e o rótulo em `shadow_map.gd`.

**Validado em tela (27/11, fim da sessão):** o jogo foi aberto e a criatura invocada. Ela recebe a iluminação da cena — capuz e ombros pegam a luz da entrada, o resto fica em sombra, sem o chapado branco que o emissivo causava na malha antiga. Pés no chão, escala coerente com a porta do prédio, e o perfil se sustenta. **34 fps** na cena externa, em build de depuração e com captura de quadro ligada, então não é número de desempenho confiável — só diz que não derrubou o jogo. Os tiros ficaram no scratchpad, que é temporário.

**Como foi capturado, caso precise repetir:** um autoload descartável (`_demo_criatura.gd`) invocava a criatura e salvava `get_viewport().get_texture().get_image()` em disco, com entrada temporária em `project.godot`. Os dois foram desfeitos depois — confira com `git status` que o `project.godot` voltou ao original. Esperar por TEMPO, não por contagem de quadros: o fade de abertura dura segundos e a 26 fps a contagem disparava no meio dele, e os primeiros tiros saíram quase pretos.

**Validado:** script descartável em headless mediu, em espaço de mundo, **24.997 triângulos, 2,200 m de altura, 1,686 m de envergadura e pés em y = 0**. `tools\godot.ps1 -Mode check` passa limpo. **Não validado:** nada em tela dentro do jogo — não abri uma partida, então não sei como ele lê na iluminação do corredor nem a que custo de quadro.

**Erro meu que vale registrar:** a primeira verificação comparou `corpo.position.y` (já com escala) contra a AABB local da `MeshInstance3D` (sem escala, porque a escala mora no nó raiz do `.glb`) e acusou a criatura 0,61 m enterrada. O script estava certo; a conta da verificação é que misturava dois espaços. Medir com `global_transform * get_aabb()` resolveu.

**Reimportação:** valeu de novo a regra do 19/11 — apagar os caches em `.godot/imported/criatura*` e o `.glb.import` antes, e rodar o editor headless **sem `--quit`** com espera e `Kill()`. Os caches de 23/11 ainda estavam lá e serviriam a malha velha.

---

## 2026-11-19 — Claude — malha nova do Mêmesis, e o reimport que o headless não faz

**O que mudou:** `game/assets/models/criatura.glb` trocado pelo modelo que o Lucas gerou em `tools/webgpu-fog` (`criatura(1).glb`, 926 KB, contra 1191 KB do de 6/11). Mesmo esqueleto e mesmo ciclo `andar`; 7710 vértices no glTF contra 11637 do anterior. O `.import` foi regerado e entra no commit junto.

**A armadilha, que custou meia hora:** `--headless --editor --quit` **não reimporta cena** neste 4.0. Copiei o `.glb` novo, rodei o import de sempre, e o Godot continuou servindo a malha velha do cache — `.godot/imported/criatura.glb-*.scn` ainda com data de 6/11. Apagar só o cache piorou: o `--quit` também não o regenera, e aí o `.glb` deixou de carregar de vez. O que funciona é o editor headless **sem `--quit`**, com tempo para a varredura terminar:

```powershell
$p = Start-Process -FilePath $godot -ArgumentList ('--headless --path "{0}" --editor' -f $proj) -PassThru -NoNewWindow
if (-not $p.WaitForExit(45000)) { $p.Kill() }
```

Godot 4.0 não tem `--import` (chegou no 4.1) nem `--quit-after`. Para PNG o `--quit` dá conta; para `.glb` não.

**Validado:** script headless descartável que instancia o `.glb` e mede o que o motor entrega — 28692 vértices antes, **18040 depois**, 10 ossos, animação `andar` presente. A contagem do Godot não é a do glTF (costuras de UV/normal, tangentes e LODs dividem vértices), então o número que prova a troca é a diferença, não o valor absoluto. `-Mode check` em `memesis_malha.gd` limpo.

**Não validado:** nada em tela. O Lucas relatou o vulto "meio bugado" antes da troca e o cabeçalho do `memesis_malha.gd` já avisa que o perfil lateral é inflado, porque a malha nasce de um desenho de frente — não investiguei se a malha nova melhora isso.

**Segunda armadilha, a que estragava a arte: a textura embutida só é extraída UMA vez.** O Lucas viu o vulto branco, sem braços e furado de lado. Dois desses três eram a mesma causa: o `.glb` traz a imagem embutida, o Godot extrai para `assets/models/criatura_0.png` na primeira importação e **nunca reextrai** — o arquivo já existe. O modelo novo ficou com a textura de 6/11 colada, e como o material é `alphaMode: MASK`, é o alfa dela que recorta a silhueta: os braços do modelo novo caíam fora do alfa velho e sumiam. Corrigido apagando `criatura_0.png`, o `.import` dele e os caches, e reimportando pelo método acima. Conferido por md5: a textura mudou (`78b8218…` → `ad58328…`), 512×768 RGBA.

**Corrigido na origem:** `tools/webgpu-fog` agora exporta a textura como **arquivo solto** em vez de embutida. O `.glb` sai com `images[0].uri = "criatura_0.png"` e o botão baixa os dois arquivos. Como PNG solto, a textura é um recurso normal do Godot e reimporta quando muda — a extração grudenta deixa de existir. Mexido em `mesh.js` (parâmetro `texturaExterna`) e `index.html` (dois downloads + aviso de onde pôr). **Validado no navegador:** o `.glb` gerado agora sai com `embutida: false` e `uri: "criatura_0.png"`, 1.345.772 bytes contra 1.449.264 com a imagem dentro, e os dois downloads disparam. Ao testar, lembre que módulo ES fica em cache por URL: recarregue com `?v=N` ou a edição em `mesh.js` não vale.

**Criatura ignorando a luz do mapa — era o material, não o Godot.** O `.glb` saía com `emissiveTexture` + `emissiveFactor: [1,1,1]`, posto de propósito para "a névoa não sumir numa cena escura". Isso é brilho próprio a pleno: a malha ignorava as luzes do prédio e aparecia branca e chapada num corredor escuro. Tirado o emissivo, sobra só a cor base e ela recebe a iluminação da cena. Se sumir demais no escuro, o lugar de compensar é uma luz na cena, não a malha brilhar sozinha. **Vale só para exportações novas** — o `.glb` que está no projeto ainda é o emissivo.

**Esqueleto plano: é por construção, não defeito.** Em `animacaoAndar` a rotação de cada osso é `[0, 0, sin(a), cos(a)]` — quaternion só com componente Z, ou seja giro no plano da imagem. E `cabeca(b)` devolve `z = 0` para todos. O rig nasce de um desenho de frente, então não há profundidade para animar: a caminhada é 2D por definição. Dar passada de verdade exige profundidade por osso, que o editor de esqueleto não tem — é trabalho de desenhar o rig em 3D, não ajuste.

**Espessura: a curva em vez da escala crua.** `halfZ` era `esp * thick`, com `esp` variando por pixel. Como `thick` multiplica tudo junto, subi-lo o bastante para dar corpo aos braços inchava o tronco muito além do necessário — queixa do Lucas. Agora é `pow(esp, 0.55) * thick`: a potência < 1 levanta os finos bem mais que os grossos. Medido no navegador, com `inflate` em 0: `thick` 10 → Z 0,16 m (antes 0,10), 20 → 0,279, 35 → 0,46. A escala global continua linear em `thick`, o que mudou foi a proporção fino/grosso, então use um número **menor** que antes. Não medi a espessura do braço isolada — isso só olhando.

**O que continua errado e é ajuste de slider, não de código:** o perfil lateral furado. A malha exportada tem **0,10 m de profundidade** contra 0,46 m da de 6/11 — uma laje. No gerador é o **espessura Z** (`thick`, hoje em 35; a exportação do Lucas saiu com ~10). **espessura XY** (`inflate`) está em 0, o que também afina os braços. Para o vulto ter corpo de lado, subir os dois e reexportar.

**Instalado em 23/11 o primeiro `.glb` já com as duas correções** (textura solta + sem emissivo), exportado pelo Lucas: 616 KB + `criatura_0.png` de 342 KB, 512×768. Confirmado pelo que o motor entrega, não pelo arquivo: `emissivo=false`, `albedo_texture=true`, 19888 vértices, ciclo `andar`. **A profundidade continua 0,100 m** — a espessura Z foi exportada baixa, então o perfil lateral ainda é uma laje.

**Erro meu que vale registrar:** tentei exportar pela própria página via script e instalei duas vezes uma textura em branco. A página perde a arte ao recarregar, e `texturaFrontal()` devolve um quadro quase branco quando não há arte carregada — `fracao opaca` enganou (contava alfa > 10 em pixels quase transparentes). O que denuncia é o **brilho médio onde é opaco**: 0,37 na textura boa contra ~1,0 na vazia. Quem exporta é o Lucas, na página, com a arte dele carregada; daqui dá para instalar e conferir, não gerar.

**Para o próximo:** `criatura(2).glb` também está em `Downloads`, gerado 17 min depois e estruturalmente idêntico (mesmos 7710 vértices, mesmo rig). Se o (1) não agradar, trocar é copiar por cima e repetir o reimport acima.

---

## 2026-11-27 — Claude — render em thread separada: não funciona no Godot 4.0

Testado sem mexer no projeto, com `--render-thread separate` na linha de comando, o mesmo percurso andando e o perfil do Lucas, duas rodadas intercaladas:

| modo | resultado |
|---|---|
| `safe` (padrão) | 113–117 fps, p95 ~12 ms; thread principal a ~100% de um núcleo |
| `separate` | **trava nas duas rodadas**, código `0xC00000FD` (estouro de pilha), sem mensagem; antes de travar, a thread principal seguia a ~98% — o trabalho não saiu dela |

Bate com o que se sabe do motor: crashes com Multi-Threaded relatados no 4.0 estável ([godot#61650](https://github.com/godotengine/godot/issues/61650)), e até a doc do 4.3 avisa que o modo "has several known bugs". **Não usar no 4.0.** Aliviar a thread principal de verdade passa por subir a versão do Godot (avaliar compatibilidade antes) ou cortar trabalho de render na CPU (a sombra do cenário é o maior item medido).

---

## 2026-11-27 — Claude — checklist de gargalo de CPU, item por item

Conferido contra a lista que o Lucas trouxe:
- **Agendamento de GPU (HAGS):** ligado na RTX 4060 (dxdiag: `Stable, Enabled: True`). O jogo usa ~3 ms de GPU; o HAGS não tem efeito mensurável aqui.
- **Thread principal:** **é o gargalo.** Medido andando: uma thread do jogo a 96% de um núcleo, a seguinte a 2%; 24 núcleos lógicos, ~20% no total. Sem `thread_model` no `project.godot` = padrão do 4.0, render na mesma thread de scripts e física. O modo multi-thread do 4.0 travou numa sessão anterior.
- **Readback da GPU:** duas `get_image()`, ambas pontuais (montagem do Mêmesis; troca de câmera no terminal). Nada por quadro.
- **Pathfinding:** não existe (Mêmesis não usa navmesh).
- **Física:** padrão (60 Hz, sem sub-steps), nenhum corpo rígido criado por script; ~1,5 ms medido.
- **Alocação por quadro:** GDScript conta referência, não tem pausa de GC. Varridos todos os `_process` e o que eles chamam: `find_children`/`load` só nas 4 reetiquetagens; `memesis_olhos` guarda a busca; tablet só trabalha visível. Corrigidos dois meus: a chave de "parado" do `light_culling` montava string a cada quadro (agora compara transformação) e `trocas_de_folhagem` instanciava o gltf do arbusto nas 4 reetiquetagens (agora uma vez).

**Achado colateral:** `Godot_v4.0-stable_win64_console.exe` é só um invólucro; o jogo roda no processo `Godot_v4.0-stable_win64.exe`. A preferência de GPU do Windows que vale é a desse (padrão), não a do console (que está em "economia") — o que eu disse antes sobre trocar a do console não muda nada.

---

## 2026-11-27 — Claude — GPU em 50% e FPS 47–140: picos de CPU da oclusão de lâmpadas

Relato do Lucas: RTX em ~50% de uso, FPS oscilando entre 47 e 80, às vezes 140 — gargalo de CPU. Os benches anteriores tinham câmera parada e escondiam isso.

**Medido com o jogador andando um percurso fixo e o perfil dele** (`.local/AppData`, sombra do cenário e oclusão por parede ligadas), desligando um sistema por vez: só `light_culling.gd` mudava a p95 (19,2 → 9,5 ms). **A causa era minha**, da mudança para 15 Hz em 2026-11-19: cada rodada revia as 32 lâmpadas de uma vez, ~10 ms de raio num quadro só, 15 vezes por segundo.

Também medido: lâmpada **escondida** custa 190–310 µs (25 pontos de amostra × raio de ~8 µs, mais saltos por vidro); visível 14–72 µs; 26 a 31 das 32 estão escondidas em qualquer ponto. O raio já usa só a camada 1.

**Mudanças em `light_culling.gd`:**
- trabalho **espalhado**: cada quadro revisa `delta × CHECK_HZ × lâmpadas` (cada lâmpada continua a ≤ 15 Hz); quadro lento não acumula dívida;
- **parado não custa nada**: mesma câmera (todas) e mesma assinatura de portas → para de revisar depois de `lâmpadas × (GRACE+1)` visitas;
- **rodízio de pontos** (`RODIZIO = 4`): sempre lâmpada, centro e vãos abertos; dos outros 23, um quarto por visita. `GRACE` 2 → 5 para cobrir o rodízio sem piscar;
- `update_doorways`/`update_exterior` com relógio próprio a 15 Hz.

**Tentado e tirado:** rever lâmpada longe (>10 m) a 5 Hz. Somado ao rodízio, o poste da rua acendia ~800 ms depois de entrar na vista (bench de conferência pegou 3 erros em 896).

**Validado:** custo medido direto, chamando `_process` do bench, andando: **0,65 ms/quadro (p95 1,0; máx 1,3)**. Conferência contra a verificação completa (25 pontos, sem rodízio) em 7 posições × 4 direções: **0 lâmpadas apagadas que deviam acender em 896**. Comparar médias entre execuções não serve aqui: o notebook varia o clock (o mesmo cenário deu 7,6 a 9,5 ms em rodadas diferentes).

**O que sobra no perfil dele:** CPU de render ~6 ms com a sombra do cenário ligada (desligar dá ~2 ms de média a menos e GPU 3,3 → 2,2 ms). É escolha dele no menu.

---

## 2026-11-19 — Claude — Jogar.cmd acusava falha depois de uma partida normal

Lucas viu "Nao foi possivel iniciar o jogo" com o jogo tendo rodado normal, fechando pelo X / Alt+F4. O lançador repassa o código de saída do Godot (`exit $LASTEXITCODE`) e o `.cmd` acusa qualquer código ≠ 0. Medido: sair pelo menu dá 0; fechar o console dá `0xC000013A`; o X da janela do jogo não consegui simular, mas é o relato dele. O log do jogo (`.local/AppData/.../logs/godot.log`) não tinha nenhum erro de script — só os vazamentos de sempre ao sair.

`tools/godot.ps1` modo `run`: se o Godot rodou ≥ 15 s, o encerramento conta como normal (`exit 0`, com uma linha dizendo o código). Falha na abertura continua sendo acusada. Testado com um Godot falso via `NIGHTSHIFT_GODOT`: abertura com código 1 em 1 s → acusa; 16 s com `0xC000013A` → não acusa; 16 s com 0 → não acusa. Limite conhecido: crash no meio da partida também deixa de pausar o console.

Commit só com o meu trecho: o arquivo tem alterações do Antigravity (modos `zoo` e remoção do BOM), que ficam no disco.

---

## 2026-11-19 — Claude — CCTV: luzes nas miniaturas e resolução em fração da tela

**Luzes apagando nas câmeras não selecionadas.** O terminal (`huds/security_console.gd`) tem três miniaturas, cada uma com lente (`Camera3D`) própria, mas `light_culling.cameras()` só conhecia o jogador e a `security_camera`. Tudo que só uma miniatura via era apagado. Além disso, fora do terminal o feed roda com `UPDATE_ONCE` a 6 Hz, que volta sozinho a `UPDATE_DISABLED`; como a lista exigia "não desligado", a câmera de segurança sumia dela quase o tempo todo. Agora: `security_camera` entra enquanto `monitor_power`, e cada lente de miniatura entra enquanto o preview dela está em `UPDATE_ALWAYS`. O teste "visto só pelo CCTV" percorre todas.

Validado com bench temporário (removido): terminal aberto, lista com 4 câmeras; print das miniaturas com e sem oclusão de lâmpadas saiu **idêntico**. A CAM-02 (corredor) estava escura nas duas — é o pisca rítmico do corredor, não culling.

**Resolução.** Feed, as três miniaturas e a fita gravada (`recording_player`) renderizam em `computer.tamanho_cctv()` = tela × `cctv_escala`. Padrão **20%** (2560×1440 → 512×288), menu "Resolução das câmeras de segurança", 10–100%, chave `cctv_resolucao`. Saíram `FEED_PARADO`/`FEED_AO_VIVO` (320×180 / 640×360) e os 384×216 fixos das miniaturas. Conferido: janela 1280×720 → todas em 256×144. FPS não medido.

**Commit só com os meus trechos** em `light_culling.gd`, `game_settings.gd` e `chapter_ui.gd` (alterações do Antigravity ficam no disco).

---

## 2026-11-19 — Claude — o "custo fixo" do interior era o monitor; o peso real era folhagem

**Os 4,17 ms que apareciam em várias vistas não são custo:** é 1/240 s. O monitor é de 240 Hz e o notebook tem duas placas (RTX 4060 + Radeon 610M; o Godot usa a NVIDIA), então a imagem passa pelo compositor do Windows, que segura o quadro na taxa da tela mesmo com vsync desligado. Na mesma vista, a GPU gastava só 2,0 ms. Desligar névoa volumétrica, glow, grão de filme, bolhas de névoa, todos os SubViewports (CCTV, mão, gravação), sombras ou cair para 50% de escala 3D não mudava o quadro — juntos, ~0,5 ms de GPU.

**O peso real estava na vista do corredor sul** (olhando a recepção e a rua pela porta de vidro): 29 milhões de primitivas por quadro. Escondendo o exterior: 5,6 M, GPU 6,0 → 1,9 ms. Dentro do exterior, **`shrub_01_1k` (Poly Haven) sozinho: 52 cópias de 156 mil triângulos = 20 M das 29 M**. Pinheiros e os 608 pedaços de carro quase não pesam.

**O LOD de malha não ajuda aqui, medido:** limiar em 1000 não tira nenhuma primitiva, nem com a malha original sem `duplicate()`. `ImporterMesh.generate_lods` no arbusto gera um nível só (59,6 mil) e só para tamanho de tela minúsculo — folhagem é feita de cartões soltos, que o simplificador não funde.

**Correção:** `tools/folhagem_leve.gd` gera `shrub_01_leve.res` (988 KB): aquele nível do Godot como base + metade dos cartões removida inteira (silhueta fica, folhagem rareia) = **27,8 mil (−82%)**. `chapter_world.trocas_de_folhagem()` troca **pela malha, não pelo nome** — o cenário editável instancia o gltf direto, sem `Art.external` — e a cópia de `preserve_pbr` ganha a versão leve com o material convertido dela. Roda nas etiquetagens de `RETAG_AT`. Medido: 52/52 trocados.

| vista | primitivas | GPU | quadro |
|---|---|---|---|
| corredor sul | 29,1 M → 13,2 M | 6,0 → 3,3 ms | 6,3 → 4,8 ms |
| recepção | 17,9 M → 4,5 M | 4,2 → 2,1 ms | 4,6 → 4,1 ms (teto 240) |

**Visual:** print de perto da floreira da entrada, original × leve: praticamente igual, só um pouco menos denso. A primeira medição depois da troca tem um soluço de compilação de shader (formato novo da malha); repetida, estabiliza.

**Próximo, se quiser mais:** os 13 M restantes na vista pesada. Mesma técnica serve para outro modelo de folhagem, mas meça antes — pinheiro e carro não pesaram.

---

## 2026-11-19 — Claude — draw calls: material e malha compartilhados

**Medido antes de mexer** (bench temporário, 6 vistas fixas, já removido): 3985 instâncias, 2269 materiais únicos, 3273 malhas únicas — e só 80 aparências distintas entre os materiais lisos. O Forward+ só instancia automaticamente quando malha **e** material são o mesmo recurso, então quase cada peça era um draw call.

**Três mudanças:**
1. `art.gd`: `preserve_pbr()` e `restyle()` duplicavam a malha importada **por cópia** do modelo; agora a conversão é feita uma vez por malha de origem e compartilhada. `Art.box()` reaproveita `BoxMesh` por tamanho e material por cor.
2. `chapter_world.gd` `box()`: mesma coisa — `BoxMesh` (com UV2) por tamanho, material liso por cor.
3. `chapter_world.gd` `fundir_materiais()` + `caixa_unitaria()`, nas mesmas etiquetagens de `RETAG_AT`: funde `StandardMaterial3D` idênticos em todas as propriedades de armazenamento, e troca toda caixa lisa (sem textura, sem triplanar, sem filho, sem escala) pela caixa 1×1×1 comum escalada. 777 caixas lisas usavam 49 materiais. **Ficam de fora** emissivo (o blecaute alterna) e o fusível (`second_floor.gd` troca a cor dele). Material novo que for alterado em jogo precisa entrar nessa exceção, senão muda junto com os iguais.

Cache fica no `Engine` (GDScript 4.0 não tem `static var`) e é solto em `chapter_world._exit_tree()` via `Art.limpar_caches()` — sem isso, 1781 malhas e 667 materiais vazavam na saída.

**Resultado** (antes → depois, mesmo bench, vsync desligado):

| vista | draw calls | fps |
|---|---|---|
| recepção | 2308 → 1603 | 213 → 219 |
| corredor norte | 2524 → 1462 | 239 → 240 |
| corredor sul | 4822 → 3113 | 155 → 155 |
| segurança | 1535 → 1285 | 239 → 239 |
| 2º andar | 4112 → 2879 | 180 → 186 |
| rua | 4236 → 3039 | 180 → 204 |

**Leitura honesta:** draw calls caíram 16–42%, mas o FPS só subiu de verdade na rua (+13%). Nas vistas internas o quadro não está preso em draw call — duas vistas param exatamente em 4,17 ms, cara de custo fixo (pós-processo/névoa volumétrica). Próximo passo é medir esse piso, não cortar mais draw call.

**Visual:** prints antes/depois conferidos na recepção e no corredor. Uma diferença no corredor era o pisca rítmico das lâmpadas (rodar de novo deu igual ao antes). Luz assada não foi conferida com as caixas escaladas — a UV2 da caixa unitária é proporcional, mas rebake pode ser necessário.

---

## 2026-11-19 — Claude — sala sumindo pela porta aberta (occluder órfão), luz a 15 Hz, LOD e alcance de móvel

**Parede/sala sumindo com o jogador no vão — causa raiz achada e corrigida.** Reproduzido com um bench temporário (câmera no vão de cada uma das 14 portas, 4 direções, oclusão ligada x desligada, `RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME`), já removido. Com **todas** as portas abertas, a oclusão ainda tirava até 34% dos objetos (Copa: 10969 → 7213). Listando os `OccluderInstance3D` vivos: as portas autoradas de `NovasSalas` (Almoxarifado, CopaFuncionarios, SalaPessoal) estavam `is_open == true` mas tinham um occluder no vão que **não era** o `leaf_occluder` delas. O adaptador de cenário duplica a porta autorada depois do `_ready`; a cópia herda o occluder como filho comum e ninguém mais o desliga. Correção em `door.gd` `add_leaf_occluder()`: apaga qualquer `OccluderInstance3D` filho antes de criar o próprio. Depois: pior vista 0,93 (a Copa ficou igual com e sem oclusão). O print de conferência saiu coberto pelo menu de pausa (o jogo pausa ao perder o foco), então a prova é a contagem, não a imagem.

**Luz/sombra a 15 Hz** (`light_culling.gd`): `_process` só roda a verificação quando acumula 1/`CHECK_HZ` s (15). Em troca, cada rodada revisa **todas** as lâmpadas em vez de 7 por quadro — latência de acender ao abrir porta ≈ 67 ms. `SLICE` saiu. `GRACE` agora conta rodadas, não quadros. FPS não medido.

**Polígonos** (`chapter_world.gd`): ~~`mesh_lod_threshold = 4.0`~~ — **removido no mesmo dia: não fazia nada.** Medido com o limiar em 1000: zero primitivas a menos. Ver a entrada "custo fixo e folhagem".

**Alcance de objetos** (`light_culling.gd`): segunda faixa — até 3 m (`MEDIO_MAX`, móvel) some a `prop_range × 2`; até 1,2 m continua em `prop_range`. Peça de arquitetura nunca entra: material do registro `world.materials` ou meta `estrutura` (posta no lambri, rodapé e friso de `wall()`, que usam material próprio). Não olhado em jogo.

**Commit só com os meus trechos:** `door.gd` e `light_culling.gd` têm alterações não commitadas do Antigravity; o índice recebeu HEAD + só as minhas edições. As dele continuam no disco, fora do commit.


---

## 2026-11-19 — Claude — oclusão de parede: um ArrayOccluder3D com a malha real

**Estado:** aplicado na branch `feat/primeiro-ato-completo`. Opção continua **desligada** por padrão.

**Por quê:** a doc oficial do Godot 4 (tutorial de occlusion culling + classe `OccluderInstance3D`) diz que o caminho certo é assar um occluder a partir da malha opaca real, e que `ArrayOccluder3D` é o equivalente disso para cenário feito por script. O que havia aqui era uma `BoxOccluder3D` por peça, e só na fachada (`OCCLUDER_KINDS == ["facade"]`), restrição posta em 2026-11-10 porque occluders internos escondiam a sala inteira.

**O que mudou (`game/scripts/chapter_world.gd`):**
- `add_occluder()` não cria mais nó nenhum: acumula `[posição, tamanho]` em `occluder_caixas`.
- `build_occluders()`, chamado no `_ready` logo após `architecture.build()`, emite **um único** `OccluderInstance3D` com um `ArrayOccluder3D` contendo todas as peças. 98 peças, 784 vértices, 2352 triângulos — casca grosseira, que é o que a doc pede.
- Cada face sai nos dois sentidos de enrolamento, para não depender de o rasterizador não descartar costas.
- `OCCLUDER_KINDS` voltou a incluir parede interna, divisória, teto e laje. As paredes **já** são construídas em pedaços em volta de cada vão (`partition()` e `window_wall()`), então a malha gerada tem os buracos de porta e de janela — era a caixa cheia que tapava o próprio vão.
- `OCCLUDER_MIN` (1,6 m nas duas maiores medidas) e `OCCLUDER_FOLGA` (encolhe 0,4 m) continuam valendo.
- Porta continua como estava: `leaf_occluder` próprio, que só oclui fechada. É exatamente o que a doc recomenda para porta.
- `chapter_ui.gd`: o rótulo da opção não diz mais "some com móvel visto de porta aberta".

**Validado:** `-Mode check` limpo; `-Mode test` (smoke) roda sem erro novo e a malha é construída (contagem acima medida com print temporário, já removido). A API `ArrayOccluder3D.set_arrays()` foi confirmada no 4.0 com um script headless.

**Testado pelo Lucas no mesmo dia: parede sumindo.** `OCCLUDER_KINDS` voltou a `["facade"]`. É a segunda tentativa de incluir parede interna, teto e laje que falha com o mesmo sintoma — a primeira foi com uma caixa por peça (revertida em 2026-11-10), esta foi com a malha real. A malha tem os vãos certos; o que derruba é a regra do motor de que a AABB do objeto precisa caber inteira dentro de **um** occluder: juntar o prédio numa malha só faz paredes vizinhas somarem e engolirem o que está à vista. **Não insista nisto sem antes olhar o buffer de oclusão no editor (Perspective > Display Advanced > Occlusion Culling Buffer) e descobrir qual peça está tapando o quê.**

O `ArrayOccluder3D` ficou: a fachada agora é uma malha só em vez de uma caixa por peça. O FPS com a opção ligada não foi medido.

---

## 2026-11-10 — Antigravity — correção de oclusão de paredes (cômodo sem paredes) e vazamento de luz através de paredes

**Estado:** aplicado localmente na branch `feat/primeiro-ato-completo`.

**Problema diagnosticado e corrigido:**
- Sintomas relatados pelo usuário:
  1. *"quando ligo a oclusao de luz as luz do comodo que deveria estar apagadas comecao a atravessar paredes"*
  2. *"e a oclusao de paredes esta deixado o comodo totalmente sem paredes mesmo com a porta aberta isso so devia acontecer com ela fechada ou fora da area de hitbox das lampadas que e verificada"*
  3. *"tudo que estiver visivel mas q pela janela ou porta aberta sera renderizado com o oclusao de parede ativado"*
- **Causas raízes:**
  1. **Oclusão de paredes (`use_occlusion_culling`):**
     - `OCCLUDER_KINDS` em `chapter_world.gd` criava `BoxOccluder3D` estáticos em todas as paredes divisórias internas, pisos e tetos de cada cômodo (`wall_cream`, `wall_green`, `wall_concrete`, `ceiling`, `floor_...`).
     - Ao abrir a porta e olhar para a sala, esses occluders internos geravam sobreposição no rasterizador de baixa resolução de oclusão do Godot 4, fazendo com que as paredes e o chão de dentro do cômodo fossem descartados (o cômodo ficava flutuando no vazio preto, "totalmente sem paredes").
     - As portas (`door.gd` e `authored_door.gd`) já implementam seu próprio `leaf_occluder` dinâmico, que fica ativo apenas quando a porta está **fechada** (`is_open == false`) e desativa quando a porta abre.
  2. **Vazamento e atravessamento de luzes (`light_culling.gd`):**
     - Em `seen_from()`, o atalho `perto_do_olho` (clamp do olho da câmera na AABB da lâmpada) encontrava um ponto na superfície externa da parede divisória no corredor. Como o jogador no corredor via a face externa da parede, `livre()` dava `true`, acendendo a lâmpada da sala mesmo com a porta fechada!
     - Em `light_on()`, `perto(lamp)` desativava `lamp.shadow_enabled` se a câmera estivesse além de `shadow_range` (14m). Uma lâmpada de interior acesa sem sombra viaja 360° através de todas as paredes sólidas de alvenaria e concreto do prédio!
     - Adicionalmente, `volumes[index].has_point(eye)` podia disparar falso positivo caso o raio de construção da AABB tivesse cruzado um vão ou porta.
- **Correções aplicadas:**
  1. `game/scripts/door.gd` e `authored_door.gd`:
     - O `leaf_occluder` da porta agora é desativado de forma absoluta quando a porta abre (`update_leaf_occluder()`): além de `visible = false`, o recurso de oclusão é anulado (`leaf_occluder.occluder = null`) e o nó é removido da SceneTree (`remove_child(leaf_occluder)`). No Godot 4.0, apenas alterar `visible = false` não removia o `BoxOccluder3D` do rasterizador de oclusão de CPU, fazendo com que o vão da porta continuasse bloqueando a visão e, ao pisar na divisória do vão, a câmera entrasse no volume do occluder e cullasse todas as paredes ao redor.
  2. `game/scripts/chapter_world.gd`:
     - `OCCLUDER_KINDS` restringido a apenas `["facade"]`. Paredes internas, divisórias, pisos e tetos não recebem occluders estáticos que ocluem a própria sala. As folhas de porta (`leaf_occluder`) cuidam da oclusão dinâmica: tapam o cômodo quando fechadas e liberam tudo perfeitamente quando abertas. Pela janela e pela porta aberta, tudo visível é renderizado sem sumiço de paredes.
  3. `game/scripts/light_culling.gd`:
     - Em `light_on()`: lâmpadas internas (`!is_outdoors`) **nunca** perdem sombra por distância enquanto estiverem acesas. Apenas lâmpadas externas (ao ar livre) podem dispensar sombra por distância.
     - Em `seen_from()`: eliminado o falso positivo de `perto_do_olho`. A verificação dentro do volume (`volumes[index].has_point(eye)`) agora exige linha de visão desobstruída até a própria lâmpada ou centro da sala, evitando acender salas fechadas através de paredes divisórias.
     - Amostragem por porta aberta: o vão de portas abertas continua em `sample_points()`, permitindo que a luz da sala acenda e saia pelo vão realista quando a porta estiver aberta, e permaneça 100% apagada (`light_cull_mask = 0`) quando a porta estiver fechada.
- **Limpeza:**
  - Removidos scripts temporários de diagnóstico criados nos testes anteriores (`test_seen.gd`, `test_vazamento.gd`, `test_seen_detail.gd`, `test_occ.gd`, `test_door_open.gd`).

**Validado de fato:**
- `tools/godot.ps1 -Mode check` concluído com código 0 (sintaxe e inferência de tipos em GDScript válidas).
- `tools/godot.ps1 -Mode test` concluído com código 0 (todas as 10 suítes de testes passaram com sucesso).

**Próximo trabalho:**
- Teste manual em gameplay para conferir a iluminação ao abrir/fechar portas e a oclusão nos cômodos do térreo e 2º andar.

---

## 2026-11-10 — Antigravity — correção de descarte de lâmpadas/malhas ao mexer nas configurações e opções de sombra

**Estado:** aplicado localmente na branch `feat/primeiro-ato-completo`.

**Problema diagnosticado e corrigido:**
- Sintoma relatado pelo usuário: "quando ativo a oclusão nas configurações a luz externa se apaga e mesmo desativando ela não volta" e "é só mexer nas configurações a lâmpada externa se apaga qualquer uma".
- **Causa raiz:**
  1. Qualquer alteração no menu chamava `game.update_setting()`, que chamava `Settings.apply()`.
  2. `Settings.apply()` reatribuía cegamente `static_shadows` e `prop_range`, disparando `collect_static()`.
  3. `collect_static()` chamava `apply_prop_range()` em todas as malhas <= 1.2 m (`PROP_MAX`). Peças das luminárias (o bulbo `SphereMesh` de 0.18 m e a cúpula `reflector` de 1.16 m) eram tratadas como pequenos props de chão e ganhavam `visibility_range_end = 14.0 m`. Como o jogador spawna a 14.83 m do poste, a lâmpada/bulbo sofria culling de distância e **desaparecia instantaneamente** ao tocar em qualquer opção do menu.
  4. Além disso, `set_static_shadows(false)` desligava `cast_shadow` do refletor do poste, destruindo o bloqueio geométrico físico que molda o cone de luz no asfalto.
  5. Desativar a oclusão (`set_enabled(false)`) não limpava nem restaurava o `visibility_range_end` das malhas em `com_alcance`, fazendo com que os bulbos continuassem invisíveis além de 14 m mesmo com a oclusão desligada.
- **Correções aplicadas:**
  1. `game/scripts/light_culling.gd`:
     - Nova verificação `is_light_or_fixture()`: protege qualquer malha filha de `LightingFixture`, malhas com materiais emissivos (`emission_enabled`), lâmpadas, bulbos e refletores.
     - `apply_prop_range()`: nunca mais aplica corte de distância em luminárias, fontes de luz, arquitetura externa ou fachada.
     - `set_static_shadows()`: preserva `cast_shadow = ON` em peças que moldam luz (`reflector` / `light_shaper`).
     - `set_enabled(false)`: restaura explicitamente `visibility_range_end = 0.0` para todas as malhas de `com_alcance` e esvazia a lista. Ao reativar (`set_enabled(true)`), restaura o ciclo limpo de grace e lâmpadas.
     - `set_prop_range()`: só refaz a coleta estática se o valor realmente mudou.
  2. `game/scripts/building_exterior.gd`:
     - `bulb()` e `reflector()` agora recebem nomes estáveis (`StreetLampBulb`, `StreetLampReflector`) e metadados (`emissive_bulb`, `light_shaper`) para proteção contra cortes indevidos de sombra e distância.
  3. `game/scripts/game_settings.gd`:
     - `Settings.apply()` tornou-se 100% idempotente: checa se os valores mudaram antes de acionar setters de `light_culling`, viewport ou recompilar o atlas de sombras do RenderingServer.

**Validado de fato:**
- `tools/godot.ps1 -Mode check` concluído com código 0.
- `tools/godot.ps1 -Mode test` concluído com código 0 (todas as 10 suítes passando: `PROP_LAYOUT`, `TABLET_CONSOLE`, `ARCHITECTURE`, `STAIR_FINISH`, `COLLABORATION`, `SOUNDSCAPE`, `EXPLORATION`, `CHAPTER1`, `CCTV_UI`, `CHAPTER2`).
- Script de reprodução automatizada confirmou que após mexer em qualquer configuração ou alternar a oclusão, o poste e seu bulbo mantêm `visibility_range_end = 0`, `cast_shadow = 1` no refletor, e a lâmpada permanece com `visible = true`, `cull_mask = 32` e `shadow_enabled = true`.

**Próximo trabalho:**
- Teste visual interativo em gameplay para validar o visual das lâmpadas e o ajuste em tempo real dos sliders.

---

## 2026-11-10 — Claude — asset zoo e medição de peso dos modelos

**Estado:** aplicado localmente, não commitado, na branch `feat/primeiro-ato-completo`.

**O que mudou:** novo `game/scenes/zoo.tscn` com `game/scripts/asset_zoo.gd` e `game/scripts/zoo_camera.gd`. A cena varre `assets/models` recursivamente, instancia cada `.glb`/`.gltf` em grade em escala real sob um suporte `Node3D` (o prop mantém o transform de raiz do glTF, para a medição bater com o que é desenhado) e põe uma `Label3D` em cada um com peso em fonte, peso no `.pck`, VRAM estimada, triângulos, superfícies e texturas. O ambiente repete os valores de `chapter_world.gd` mais uma `DirectionalLight3D` de apoio: sem ela a grade fica preta no ambiente do prédio. `wrad_arms` e `criatura.glb` ficam fora por terem escala e rig próprios.

**Como o peso é medido:** fonte = o arquivo no repositório mais, no caso de `.gltf`, o `.bin` e as imagens lidas do JSON; `.pck` = os `dest_files` do `.import` do modelo e de cada imagem. São números diferentes e os dois importam. VRAM = soma dos pixels das texturas únicas por material × RGBA8 × 1.33 de mipmap; é teto, não valor exato, porque a compressão do `.ctex` reduz o real. As texturas são achadas varrendo as propriedades do material terminadas em `texture`, em vez de uma lista fixa de slots que envelheceria calada quando o importador de glTF mudasse.

**Novos modos em `tools/godot.ps1`:** `-Mode zoo` abre a cena; `-Mode zoo-report` roda headless e escreve `docs/asset-weights.md`. Ambos passam pelo `Prepare-Imports`, e `zoo-report` falha se a saída não tiver tabela, em vez de gravar um arquivo vazio.

**Números desta rodada:** 47 modelos, 90.5 MB em fonte, 189.9 MB no `.pck`, 748.2 MB de VRAM estimada, 1.254.834 triângulos, 586 superfícies. Os três mais pesados no `.pck` são `pine_sapling_small` (32.6 MB, 398 mil triângulos), `potted_plant_01` (14.4 MB) e `shrub_01` (12.6 MB) — a vegetação Poly Haven, e o sapling sozinho é quase um terço dos triângulos do acervo. `korean_fire_extinguisher_01` lidera a VRAM com 47.9 MB em 9 texturas para 9.913 triângulos. Os modelos Kenney custam de 7 a 19 KB e zero textura (cor por vértice).

**Validado de fato:** `-Mode check` com código 0; `-Mode zoo-report` gerou a tabela sem nenhum erro no log; a cena rodou com `--quit-after 180` no Forward+ sem erro de script, só os avisos conhecidos de shader/RID do FogVolume ao encerrar. Não foi feita inspeção visual da grade: não há captura desta rodada, e a leitura das etiquetas, o espaçamento entre vizinhos e a câmera livre seguem sem conferir na tela. `-Mode test` não foi executado — nada no caminho do jogo foi tocado.

**Próximo trabalho:** olhar a grade na tela e ajustar `ROW_WIDTH`/`SPACING` se os props grandes se encostarem. A medição já serve de base para decidir se a vegetação Poly Haven entra como é ou precisa de uma versão reduzida, e se o extintor justifica 9 texturas.

---

## 2026-11-05 (4) — Codex — integração para PR e regressões de colaboração

**Estado:** integração preparada na branch `codex/integracao-codex-claude`, com destino `feat/primeiro-ato-completo`. Preservados os commits locais, as edições manuais do cenário e as alterações documentadas pelo Claude. Não foi feita a refatoração ampla dos capítulos.

**Integração remota:** incorporado o commit do colega `09b5014` (poste com OmniLight3D, cúpula e bulbo). Em `game/scripts/building_exterior.gd`, a resolução mantém o poste Poly Haven e sua colisão, adapta a altura da luz/cúpula ao modelo importado e abre a base inferior da cúpula (`cap_bottom = false`) para não bloquear a luz. Não há poste procedural duplicado. Essa resolução passou por check/test; não foi inspecionada visualmente nesta rodada.

**Escopo publicado:** cenário editável e preservação das posições dos objetos interativos; salas de apoio, chaves, armário da TI e inventário; modelos CC0 de bancos/livros e ambientação do Claude; acabamento e parapeitos da escadaria; correções do Claude de portas, materiais, configurações, pausa e checkpoints. As cenas, scripts, licenças e documentação necessários seguem juntos para evitar referências ausentes.

**Cobertura acrescentada:** `game/scripts/collaboration_tests.gd`, chamado por `chapter_tests.gd`, exercita gravação com reserva, recuperação após truncamento deliberado do JSON principal, restauração de índices/seqüência de disjuntores/porta de rede como inteiros e bloqueio de fechamento com jogador no vão. Usa arquivos de teste isolados e restaura o estado ao final.

**Validação efetivamente executada após integrar:** `tools/godot.ps1 -Mode check` e `-Mode test` concluíram com código 0 no Godot 4.0.stable. Dez marcadores passaram, incluindo `COLLABORATION_TEST_OK`, `STAIR_FINISH_TEST_OK`, `PROP_LAYOUT_TEST_OK`, `EXPLORATION_TEST_OK`, `CHAPTER1_TEST_OK` e `CHAPTER2_TEST_OK`. Logs locais ignorados: `.local/pr-final-check.log` e `.local/pr-final-test.log`. O erro de parse JSON no teste é provocado para verificar a recuperação pela reserva; persistem os avisos conhecidos de shader/RID do FogVolume ao encerrar.

**Sugestões avaliadas / próximo trabalho:** separar persistência de `chapter.gd` (por exemplo `checkpoint.gd`) e menus/configurações de `chapter_ui.gd` antes do capítulo 3; centralizar entrada em ações do InputMap. Fazer em PR próprio, preservando comportamento e checkpoints. Uma alteração da altura das mesas exige reposicionar seus objetos apoiados. Modelos decorativos adicionais são uma tarefa posterior. Permanecem pendentes o playtest manual de Alt+Tab/configurações, a inspeção visual completa da ambientação do Claude e do poste integrado e a exportação de release; os testes automatizados não comprovam esses pontos.

---
## 2026-11-05 (3) — Codex — piso e parapeito da escadaria principal

**Estado:** aplicado localmente, não commitado. Validado no Godot 4.0.stable com `check`, `test` e capturas da escadaria.

**Preservação:** lidos `AGENTS.md`, `CLAUDE.md` e as duas entradas anteriores do Claude. Antes de editar, os modos `check` e `test` passaram na versão que continha as alterações dele. Não foram alterados seus scripts de portas, configurações, salvamento ou ambientação. Comparação da cena antes/depois: 3.807 nós originais mantidos, sem alteração de seus transforms; referência a `ambientacao.tscn` preservada.

**Arquivos e motivo:**
- `game/scenes/cenario_editavel.tscn`: concreto fotográfico nos três patamares; laje/piso com colisão no térreo sob os lances, cobrindo o terreno externo que aparecia dentro da escadaria; parapeitos no bordo livre do patamar superior, com capeamento e corrimão, preservando a entrada do lance.
- `game/scripts/stair_finish_tests.gd`: verifica suporte do piso, texturas, colisão dos parapeitos, caminho livre na subida e tentativa real de caminhar para fora do patamar.
- `game/scripts/chapter_tests.gd`: inclui esse caso na regressão existente, mantendo referência ao objeto de teste durante os awaits.
- `README.md`: informa localização do acabamento editável.
- `docs/HANDOFF.md`: registro da integração.

**Validação depois da edição:** `check` e `test` passaram (código 0), incluindo `STAIR_FINISH_TEST_OK`, `PROP_LAYOUT_TEST_OK`, `TABLET_CONSOLE_TEST_OK`, `ARCHITECTURE_TEST_OK`, `SOUNDSCAPE_TEST_OK`, `EXPLORATION_TEST_OK`, `CHAPTER1_TEST_OK`, `CCTV_UI_TEST_OK` e `CHAPTER2_TEST_OK`. Capturas renderizadas e inspecionadas: `.local/main-stair-ground.png`, `main-stair-approach.png` e `main-stair-upper.png`. Piso e proteção conferidos por baixo, na chegada e no patamar. Persistem os avisos antigos de liberação do shader/RID do FogVolume no encerramento; nenhum erro de script ou caso de teste falhou na execução final.

**Para o próximo agente:** o acabamento está no grupo `Predio/Escadas_2075/AcabamentoEscadariaPrincipal`. Edite a cena salva; não regenere o cenário. Os testes desta tarefa não substituem os testes manuais de Alt+Tab/configurações/porta no vão nem um teste de corrupção deliberada do save com recuperação da reserva, apontados pelo Claude.

---

## 2026-11-05 (2) — Claude — geometria, texturas e ambientação das salas novas

**Estado:** aplicado na pasta de trabalho, **não commitado** e **não validado no Godot** (sem Godot nem shell nesta máquina). Soma-se à entrada anterior, também pendente de validação.

**Pendente para o próximo agente com Godot:**
1. Abrir o editor e aguardar a importação; abrir `res://scenes/ambientacao.tscn` e conferir se os modelos aparecem (o script `prop_slot.gd` é `@tool`).
2. `-Mode check` e `-Mode test` (`tools/godot.ps1`). Atenção a `EXPLORATION_TEST_OK`, `PROP_LAYOUT_TEST_OK` e `ARCHITECTURE_TEST_OK`.
3. Percorrer copa, almoxarifado, pessoal, segurança, escada de serviço e fim do corredor do 2º andar. Conferir: porta aberta sem folha duplicada, sem fresta acima das portas, sem piscar nas paredes, e orientação de cadeiras, estante e gaveteiro.
4. Se o banco (`painted_wooden_bench`) ou a luminária ficarem de costas, gire o nó em `ambientacao.tscn` (180°).

**Causas encontradas e correções:**

| Problema (capturas do Lucas) | Causa | Correção |
|---|---|---|
| Folha de porta fechada no vão com a porta aberta (copa) | `compact_models()` da migração reinstanciou o `interior_door.glb` inteiro ao lado do `pivot`, que já tem folha/dobradiças/maçaneta | `authored_door.gd` oculta, no modelo fixo, tudo que não for `Frame*` |
| Fresta preta acima das portas novas | Verga a 2,70 m, batente termina a 2,60 m (as do prédio começam a 2,50 m) | Vergas das 3 portas com 2,50–3,00 m em `novas_salas.tscn`; `tools/add_exploration_rooms.gd` corrigida |
| Texto espelhado "COPA / FUNCIONÁRIOS" visível de dentro | `Label3D` dupla face atrás da verga | `double_sided = false` nas 3 etiquetas |
| Paredes/teto/piso das salas novas destoando | Os 6 materiais de `novas_salas.tscn` foram gravados **sem texturas** e com parâmetros padrão (tint creme, pattern 0) | Corpos copiados dos materiais equivalentes de `cenario_editavel.tscn` (texturas + parâmetros) |
| Parede creme sem rodameio na copa; concreto no almoxarifado | `wall_cream`/`wall_concrete` e sem o rodameio que `chapter_world.wall()` cria | Paredes novas em `wall_green` + rodameio, rodapé e friso |
| Parede do almoxarifado piscando | Ocupava exatamente o volume da parede de concreto da escada de serviço (faces coplanares) | Virou revestimento fino só do lado da sala (`Fix_alm_*`) |
| Rodameio/rodapé aparecendo e piscando dentro da escada de serviço | Paredes da escada (`MeshInstance3D_2807/2810` e verga `2808`) no mesmo plano do rodameio da segurança/técnica | Recuadas 2 cm em X em `cenario_editavel.tscn` |
| Faixa piscando na segurança e técnica junto à torre da escada | Pontas das paredes `2800`/`2797` no plano da face interna da sala | Encurtadas 2 cm |
| Fim do corredor do 2º andar piscando verde/creme | `2915` (verde) e `3175` (creme) no mesmo volume | `2915` avançada 2 cm para dentro |
| Teto da escada piscando junto à fachada | Base de `2803` no plano da cornija `0117` | Teto 1 cm mais baixo |
| Cadeira, cabideiro, lixeira e caixas simplificados | Modelos Kenney | Copa/pessoal: removidos de `novas_salas.tscn`; segurança/recepção/técnica: `visible = false` em `cenario_editavel.tscn`; substituídos por Poly Haven em `ambientacao.tscn` |
| Gaveteiro da sala de pessoal de frente para a parede | Rotação +90° (a frente do modelo é +Z) | −90° |

**Novo:** `game/scripts/prop_slot.gd` e `game/scenes/ambientacao.tscn`, com 37 objetos e 4 quadros de avisos/calendário nos dois andares, usando só modelos CC0 que já estão no projeto. Os objetos ficam fora das posições usadas pelos testes (`reachable`/`cross_door`); na segurança não têm colisão nova. `exploration.gd` aplica a camada do 2º andar em `Ambientacao2Andar`. README: seção "Ambientação editável".

**Como foi verificado (fora do Godot):** leitor próprio de `.tscn` (transformações em coordenadas do mundo) + rasterização das caixas em várias alturas; procurou frestas batente/verga, paredes abaixo do teto, fendas entre segmentos e faces coplanares com materiais diferentes; e checou referências `ExtResource/SubResource`, nós órfãos e sobreposição dos objetos novos com paredes e móveis. Modelos importados (`.glb/.gltf`) e malhas não-caixa não entram nessa verificação.

**Sugestões para depois:** mesas `metal_office_desk` estão esticadas em altura (1,08 m contra 0,79 m do modelo), mas há itens de roteiro apoiados nelas, então não mexi. Cabe baixar mais modelos CC0 (armários de vestiário, geladeira, bebedouro) com `tools/download_polyhaven_models.ps1` e criar nós em `ambientacao.tscn`.

---

## 2026-11-05 — Claude — revisão geral e correções de robustez

**Estado:** aplicado na pasta de trabalho, **não commitado** e **não validado no Godot** (o Claude não tinha Godot nem shell nesta máquina). Branch atual da pasta: `feat/primeiro-ato-completo`.

**Pendente para o próximo agente com Godot:**
1. `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode check`
2. `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode test`
3. Teste manual rápido: Esc > Configurações > Controles e vídeo; Alt+Tab durante a exploração; tentar fechar uma porta parado no vão; salvar, fechar e carregar checkpoint.
4. Se tudo passar, commitar numa branch própria (ex.: `fix/saves-e-configuracoes`) e abrir PR.

**Mudanças:**

| Arquivo | O quê | Por quê |
|---|---|---|
| `game/scripts/chapter.gd` | `save_game` grava em `.tmp` e troca pelo checkpoint, mantendo `chapter1.bak.json`; `load_game` valida via `read_checkpoint()` e cai para a reserva se o principal falhar | Fechar o jogo no meio da escrita deixava um JSON truncado e o save perdido |
| `game/scripts/chapter.gd` | Ao carregar, `verified`, `flags.power_sequence` e `flags.patch_port` voltam a ser `int` | O JSON devolve float; no Godot 4 `[2.0] != [2]` e `[0.0].has(0)` é falso. Efeitos: sequência de disjuntores recusada após carregar no meio dela; câmeras verificadas sem ✓ no console e contagem duplicada em `verify_camera` |
| `game/scripts/main.gd` | F1/F3/F4/F5 só funcionam com `OS.is_debug_build()` | Em export de release o jogador conseguia destrancar todas as portas, voar e invocar o vulto |
| `game/scripts/main.gd` | Pausa automática em `NOTIFICATION_APPLICATION_FOCUS_OUT` (só em exploração livre; desligável) | Alt+Tab deixava o jogo correndo, com eventos de susto acontecendo sem o jogador |
| `game/scripts/game_settings.gd` (novo) | Preferências em `user://settings.cfg`: sensibilidade, inverter Y, tela cheia, pausa ao perder foco | Não havia como ajustar o mouse nem a janela |
| `game/scripts/player.gd` | `sensitivity`/`invert_y` como variáveis; flag `--smoke-test` lida uma vez | Suporte às configurações; evita alocar a lista de argumentos a cada movimento do mouse |
| `game/scripts/chapter_ui.gd` | Página "Controles e vídeo"; título da pausa mostra o capítulo atual | Antes dizia "O Primeiro Turno" também no capítulo 2 |
| `game/scripts/door.gd` | O jogador não fecha a porta estando no vão (aviso na legenda) | A colisão volta no início do fechamento e empurrava o jogador para dentro da parede/outro cômodo. Eventos do roteiro (`set_open`/`restore_open` diretos) não são afetados |
| `README.md`, `docs/CHAPTER_1.md`, `docs/HUD_ARCHITECTURE.md` | Documentam as configurações, as teclas de debug e o save com reserva | — |
| `AGENTS.md`, `CLAUDE.md`, `docs/HANDOFF.md` | Protocolo de colaboração Codex + Claude | Pedido do Lucas: trabalho conjunto dos dois agentes |

**Observações da revisão (não alteradas, para decidir depois):**
- `project.godot` ainda declara `config/features` com "GL Compatibility", embora o renderizador seja Forward+. O próprio editor reescreve esse campo ao salvar as configurações do projeto; não foi editado à mão para não conflitar com o editor aberto.
- `chapter.gd` e `chapter_ui.gd` concentram muita lógica (roteiro, saves, todos os menus). Vale separar saves (`checkpoint.gd`) e menus de pausa/configuração antes do capítulo 3.
- Mapeamento de teclas fixo em código (`configure_input` e `physical_keycode` espalhados). Um remapeamento futuro deve passar tudo para ações do InputMap.
- Os testes não cobrem: save com reserva, normalização de tipos e bloqueio da porta no vão. Sugestão: casos em `chapter_tests.gd` gravando um JSON truncado no principal e conferindo o carregamento da reserva.

## 2026-11-06 — Claude — protótipo WebGPU da criatura de névoa (fora do Godot)

Banco de testes em `tools/webgpu-fog/index.html` para fechar o visual do vulto
volumétrico ANTES de gastar tempo com `FogVolume` no Godot. Não toca no jogo.

Como rodar: servir a pasta (`python -m http.server`) e abrir
`index.html?img=arquivo.png`, ou arrastar um PNG na página. Precisa de WebGPU
(Chrome/Edge 113+).

| O quê | Por quê |
|---|---|
| Raymarch de volume com densidade vinda da silhueta | É o equivalente do `void fog()` do Godot; o que for calibrado aqui porta direto |
| Máscara reconstruída pelo brilho quando o PNG não tem alpha | As artes de referência do Lucas são RGB com o xadrez gravado nos pixels; sem isso o volume vira um bloco |
| Espessura em Z vinda de um borrão da própria silhueta | Tronco grosso, dedo fino: é o que tira o aspecto de recorte chapado |
| Espessura em XY por dilatação (anel de 6 amostras) | Engorda o corpo sem mexer na arte |
| Slider silhueta ↔ desenho | O tom da arte modula a densidade: define quanto do desenho aparece na névoa |
| Câmera orbital, cor, brilho próprio, congelar animação | Avaliar o efeito parado e de vários ângulos |

**Sub-setor de esqueleto** (`tools/webgpu-fog/skeleton.js`): esqueleto humanoide
base de 10 ossos que o Lucas arrasta para encaixar na arte. Cada osso tem um
alcance (a regiao da imagem que ele leva junto); girar o osso distorce aquela
regiao, dando andar/sentar sem redesenhar frame a frame. A deformacao e feita
invertida (para cada pixel de saida, de onde ele veio) e assada na CPU a no
maximo 512px de largura, so quando a pose muda — assim o shader nao paga nada
por amostra. Tem preset de caminhada e exporta `esqueleto.json`.

**Ordem de trabalho** (definida pelo Lucas): primeiro fecha o MODELO, depois
anima. "salvar modelo" grava o visual pronto de N angulos num sprite sheet
(impostor) e "usar modelo salvo" passa a mostrar o angulo mais proximo em vez
de marchar o volume — mesma imagem, custo de um sprite. O raymarch roda uma vez
por angulo na gravacao e nunca mais. A saida do shader passou a ter alpha (o
fundo virou CSS) para o png salvo poder ser composto em cima de qualquer cena.

**Malha 3D** (`tools/webgpu-fog/mesh.js`): "exportar .glb" extrai a superficie
do mesmo campo de densidade (surface nets, nao marching cubes: mesma superficie
para formas gordas, sem as tabelas de 1400 numeros) e grava um glTF binario com
UV planar frontal, a arte como textura e os ossos do editor como skin. No Godot
abre como MeshInstance3D + Skeleton3D, entao a animacao passa a ser nativa.

**Validado:** renderiza sem erro de console no Chrome, com a arte do ceifador;
girar um osso deforma a regiao certa; o modo solido bate com o volumetrico.
No modo solido o esqueleto deforma na GPU, nao na CPU: como ali nao ha volume
para remarchar, a pose vira algumas contas por pixel sobre o quadro gravado
(ossos vao num storage buffer). Resultado: posar e andar rodam ao vivo, sem
rebake. No modo volumetrico continua sendo a CPU, com rebake limitado.
**Não validado:** FPS real (medido só no pane do app, que vem throttled) e o
comportamento no Godot — nada foi portado ainda.

**Limite conhecido:** um PNG de frente não tem perfil lateral. Até ~±60° lê como
criatura; a 90° vira um borrão. Saídas: billboard (o volume sempre encara a
câmera), ou uma segunda silhueta de perfil para cruzar os dois volumes.

## 2026-11-06 — Claude — Mêmesis de malha andando entre as salas (F5 vira lista)

A criatura do protótipo WebGPU entrou no jogo como quarto vulto, para medir se
vale trocar névoa volumétrica por malha animada.

| Arquivo | O quê | Por quê |
|---|---|---|
| `game/scripts/memesis_malha.gd` (novo) | Carrega `assets/models/criatura.glb`, toca o ciclo "andar" e ronda o térreo: corredor, segurança, arquivo e sala técnica | Os três vultos de névoa são campo de densidade e não têm corpo: só deslizam. Este anda de verdade, com Skeleton3D |
| `game/scripts/chapter_world.gd` | Cria `figure_mesh` ao lado de `figure` e `figure_volume` | O capítulo não sabe que ele existe, igual ao `figure_volume` |
| `game/scripts/main.gd` | F5 deixou de invocar direto e passou a abrir uma lista dos Mêmesis disponíveis | Eram três vultos e um atalho só; agora quem testa escolhe sem decorar tecla por vulto |
| `game/assets/models/criatura.glb` | A malha exportada, com esqueleto de 10 ossos e a animação "andar" dentro | — |

O `.glb` sai de `tools/webgpu-fog` (botão "exportar .glb"). A textura é a frente
já renderizada com névoa, não a arte crua: com a arte crua a malha ficava preta
no Godot, porque o desenho é quase todo preto. O material é emissivo pelo mesmo
motivo — numa cena escura como a do jogo ela sumiria.

**Validado** com o Godot deste projeto: smoke test passa (`tools\godot.ps1 -Mode
test`); a lista do F5 abre com as cinco entradas e fecha; o vulto de malha anda
6,6 m em 15 s e passa por quatro pontos da ronda, com o ciclo tocando.
**Não validado:** como fica em tela, de perto e com a iluminação do corredor —
nada disso foi visto rodando o jogo de verdade.

**Limite conhecido:** a malha vem de um desenho de frente, então de lado ela
engorda. A ronda é um caminho fixo, sem navegação nem colisão: ela atravessa
porta fechada e móvel no caminho.

## 2026-11-06 — Claude — Medição de FPS: o custo não são os efeitos

Medido com bench temporário (vsync off, 1280x720, 90 quadros por amostra, GPU
RTX 4060 Laptop) em três pontos. O bench foi removido depois; nenhuma
otimização foi aplicada — isto é só o diagnóstico.

Inventário da cena: 36 luzes, **29 com sombra**, **4422 MeshInstance3D**, feed
do CCTV já em 640x360.

| Configuração | corredor | recepção | rua |
|---|---|---|---|
| base (tudo ligado) | 44 fps | 34 fps | 26 fps |
| sem desconforto / névoa / glow / grão | sem ganho (dentro do ruído, ±3 ms) | — | — |
| feed do CCTV pausado | 114 fps | 77 fps | 43 fps |
| feed a 6 Hz | 99 fps | 66 fps | 40 fps |
| props < 0,8 m sem sombra (2217 malhas) | 52 fps | 42 fps | 30 fps |
| feed 6 Hz + props sem sombra | 123 fps | 75 fps | 48 fps |
| sem sombra nenhuma | ~170 fps | ~175 fps | ~160 fps |

O custo é sombra, não efeito. O `SubViewport` do CCTV roda `UPDATE_ALWAYS` e
re-renderiza as 29 sombras todo quadro: com as sombras desligadas, o feed fica
de graça (5,9 ms com feed vs 5,8 ms sem). Atlas de sombra em 2048 e
`distance_fade` nas luzes não mudaram nada — não é resolução de atlas nem
alcance, é quantidade de caster × luz.

**Validado:** os números acima, medidos. **Não validado:** nada foi alterado no
jogo; o impacto visual de congelar/afinar o feed e de tirar sombra dos props
pequenos não foi visto em tela.

### Complemento — hitbox de luz: qual critério paga

Mesmo bench, agora ligando/desligando sombra por luz segundo quatro critérios
(28 luzes com sombra):

| Critério | luzes mantidas | corredor | recepção | rua |
|---|---|---|---|---|
| base | 28/28 | 44 fps | 34 fps | 26 fps |
| hitbox dentro do quadro da câmera | 27, 27, 28 | 42 fps | 34 fps | 25 fps |
| até 12 m do jogador | 24, 20, 6 | 44 fps | 34 fps | 30 fps |
| **com linha de visão (raycast)** | **4, 4, 1** | **78 fps** | **73 fps** | **46 fps** |

O teste de frustum não rejeita nada: num prédio, quase toda lâmpada está dentro
do quadro e atrás de uma parede. O que paga é justamente a oclusão.

`shadow_enabled = false` por linha de visão **vaza luz pela parede** — a
recepção ficou visivelmente mais clara que a base (comparar
`.local/luz-recepcao-A-base.png` com `-D-linha-de-visao.png`). Apagar a luz
inteira (`visible = false`) pelo mesmo critério dá o mesmo FPS (78/74/46) e a
imagem bate com a base.

Thread model: o projeto não cria nenhuma `Thread` nem usa `WorkerThreadPool`, e
`rendering/driver/threads/thread_model` está no padrão da engine (1). Subir para
2 (multi-thread) **derruba o jogo** no Godot 4.0 em menos de um segundo, sem
mensagem de erro. Não é a alavanca: o gargalo é volume de draw call
(27 mil no corredor, 46 mil na rua), que thread de jogo não reduz.

**Validado:** números e capturas acima. **Não validado:** o efeito do raycast em
movimento (pop ao cruzar porta) e o que acontece com o feed do CCTV quando a luz
é apagada por falta de linha de visão *do jogador* — a câmera do CCTV olha outro
lugar e precisaria do mesmo teste.

## 2026-11-06 — Claude — Qualidade de luz: oclusão de lâmpadas no menu

A hitbox de luz foi testada recortada nas paredes, como pedido: 6 raios por
lâmpada a partir do filamento, cortando a caixa de alcance na primeira parede
de cada eixo. O volume cai para 44% do original — e **não muda nada**
(49,66 ms → 49,90 ms, 20,1 → 20,0 fps). O frustum é um cone saindo do olho:
ele não sabe o que é parede. Recortar a caixa não tira a caixa do cone.

O que paga é o raio. Medido na mesma rodada, corredor / recepção / calçada:

| critério | lâmpadas acesas | fps |
|---|---|---|
| base | 28/28 | 20 / 38 / 25 |
| hitbox recortada, só frustum | 25–28/28 | 20 / 37 / 25 |
| raio ao centro da lâmpada | 1–4/28 | 34 / 72 / 46 |
| **hitbox recortada + raio ao volume** | 1–4/28 | **71 / 73 / 35** |
| **idem, sem mexer em `visible`** | — | **74 / 72 / 35** |

| Arquivo | O quê | Por quê |
|---|---|---|
| `game/scripts/light_culling.gd` (novo) | Mapeia o volume iluminado de cada lâmpada uma vez e reavalia 7 lâmpadas por quadro | A geometria é estática: o recorte nas paredes não precisa rodar de novo |
| `game/scripts/chapter_world.gd` | Cria o nó depois de montar os dois andares | Precisa das 28 lâmpadas já no lugar |
| `game/scripts/game_settings.gd` | Chave `light_culling`, ligada por padrão | Preferência de vídeo, junto de tela cheia e sensibilidade |
| `game/scripts/chapter_ui.gd` | Tela "Qualidade de luz" no menu de pausa | Pedido: poder desligar |

O nó **não escreve `visible`** — desliga `shadow_enabled` e zera o
`light_cull_mask`. Quem manda em acesa/apagada continua sendo o capítulo (ritmo
do corredor, blecaute, energia), que escreve `visible` em cinco lugares; as
duas coisas brigariam. Custa ~3 fps a mais que mexer em `visible` e não encosta
na lógica do jogo. A câmera do CCTV entra no teste junto com a do jogador,
senão a CAM-04 escureceria quando o jogador está longe do terminal.

**Validado:** números acima; `check` limpo; as dez suítes do smoke test passam.
**Não validado:** o jogo em movimento — se a luz pisca ao cruzar uma porta (há
2 quadros de tolerância contra isso, não testados em jogo) e se o facho que
escapa por porta aberta sobrevive. Nada disso foi visto rodando.

**Aviso de medição:** o valor absoluto varia muito entre execuções nesta
máquina — a mesma cena deu de 13,7 ms a 49,7 ms de base em rodadas diferentes.
Só comparações dentro da mesma rodada valem. Uma rodada foi descartada porque a
janela perdeu o foco e o jogo pausou sozinho no meio da medição.

## 2026-11-06 — Claude — Mapa de sombras fixas x dinâmicas (`-Mode shadows`)

Pergunta: dá para assar a sombra do cenário e calcular ao vivo só a dos
personagens e da lanterna? Medido primeiro, com a lanterna acesa e as 4202
malhas estáticas deixando de projetar:

| | hoje | só personagens projetam |
|---|---|---|
| recepção | 66 fps | 151 fps |
| sala de segurança | 86 fps | 159 fps |
| corredor | 76 fps | 192 fps |

Isso é em cima da oclusão de luz já entregue. O preço aparece ao comparar
`.local/casters-parede-A-base.png` com `-B-so-personagens.png`: a sala fica mais
clara e chapada, a cadeira perde o apoio no chão e o teto acende.

**Limite do motor:** `cast_shadow` é da malha, não da luz. Não existe, no Godot
4.0, "esta parede projeta para a lanterna mas não para a lâmpada do teto" — ou
projeta para todas, ou para nenhuma. Como a lanterna se move, a sombra dela
nunca é assável. Por isso a decisão tem de ser malha a malha, e não no atacado.

| Arquivo | O quê |
|---|---|
| `game/scripts/shadow_map.gd` (novo) | Classifica cada malha em sombra fixa ou dinâmica e escreve o resumo |
| `tools/godot.ps1` | Modo novo `-Mode shadows` |
| `game/scripts/main.gd` | Gancho `--map-shadows` |
| `docs/shadow-map.md` (novo, versionado) | O mapa: 3737 fixas, 685 dinâmicas |

Dinâmico é porta (gira), objeto interativo da história, os três vultos e a
névoa; o resto é fixo. A identidade no resumo é o id da porta/objeto ou o
script de quem construiu — o nome automático do Godot (`@@102`) mudaria a cada
execução e faria o diff piscar inteiro.

**O mapa já pagou na primeira rodada:** três portas (`break_room`, `personnel`,
`stores`) apareceram como fixas. São `authored_door.gd`, que herda de
`door.gd`, e a comparação de script direto não pegava a herança. Assadas,
teriam perdido a sombra ao abrir. Corrigido com a cadeia de herança; passaram
para dinâmicas e o total subiu de 550 para 685.

**Validado:** `check` limpo, as dez suítes passam, o mapa roda e o diff é
estável. **Não validado:** nada foi assado — o Godot 4.0 não desdobra UV2 em
tempo de execução, então o caminho continua sendo `Decal` à mão. As 685
dinâmicas são contagem conservadora: quadro de avisos e planta de parede são
`interactable.gd` e entraram como dinâmicos sem nunca se mexerem.

### Correção — a sombra fixa agora é desligável de verdade

O relato era de que a melhoria de 151 fps não tinha acontecido. Confirmado: ela
nunca foi aplicada — só medida. O que estava no jogo era a oclusão de luz, e
essa **funciona** (recepção, medido com o jogo rodando): 32,0 fps com a opção
desligada contra 71,3 com ela ligada, 21 das 25 lâmpadas apagadas.

Faltava o segundo passo, que agora existe como opção: **Sombra do cenário**,
em Configurações → Qualidade de luz. Desligada, só personagens, portas e
objetos da história projetam.

| modo | recepção |
|---|---|
| tudo como era antes | 32,0 fps |
| só oclusão de luz (já estava) | 71,3 fps |
| oclusão + sombra do cenário desligada | **143,0 fps** |

A classificação é a mesma de `docs/shadow-map.md` — `light_culling.gd` carrega
`shadow_map.gd` e usa o mesmo `reason()`, para o menu e o mapa nunca
discordarem. Confere: 3737 malhas, o número do mapa.

Dois erros meus no caminho, dos quais a medição serve de prova:
- a lista era montada no `_ready` do mundo e pegava 2796 das 3737 malhas — ali
  metade do cenário ainda não nasceu. Passou a ser montada na hora de desligar.
- malhas efêmeras (névoa, puffs) morrem no meio do turno e a lista guardava
  referência podre (`Invalid set index 'cast_shadow' on previously freed`).
  Agora passa por `is_instance_valid`.

**Padrão:** ligada, ou seja, o visual de hoje. Desligar dobra o FPS e achata a
cena (ver as capturas `casters-parede-*`), e isso é decisão de direção de arte,
não minha.

**Validado:** números acima com o jogo rodando; `check` limpo; as dez suítes
passam. **Não validado:** o jogo em movimento com a sombra do cenário
desligada.

### Padrão invertido — o jogo abre com a sombra do cenário desligada

As duas opções continuam no menu; o que mudou é o padrão. `static_shadows`
agora nasce `false` em `game_settings.gd` e no próprio nó.

Verificado com o `settings.cfg` apagado, medindo o jogo como ele abre:

| | recepção |
|---|---|
| como o jogo abre agora | **143,0 fps** |
| ligando "Sombra do cenário" no menu | 67,4 fps |
| desligando de novo | 143,2 fps |

**Terceiro erro meu na mesma feature, pego na medição:** com o padrão
desligado, o arranque pegava só **2796 das 3737 malhas** (1260 realmente sem
sombra) e entregava 94 fps em vez de 143 — as preferências são aplicadas no
`_ready` do `main`, e o cenário ainda está nascendo ali. Agora a lista é
remontada nos quadros 30, 120 e 300; depois de ~3 s ela bate com o mapa
(3737) e o FPS assenta em 143.

A coleta custa **27 ms**, medido — é varredura de 4422 malhas com
classificação por herança. Por isso ela roda três vezes no arranque (durante a
cartela de abertura) e depois só quando o menu mexe na opção, nunca em laço.

**Limite conhecido:** objeto de cenário que a história criar depois dos
primeiros 3 s continua projetando sombra até alguém mexer na opção. São
poucos, e os que aparecem no meio do turno (vultos, névoa) são dinâmicos de
propósito.

**Validado:** números acima com o jogo rodando e preferências zeradas; `check`
limpo; as dez suítes passam. **Não validado:** o jogo em movimento, e as três
pausas de 27 ms no arranque não foram observadas em tela.

## 2026-11-07 — Claude — Correção: assar sombra É possível no Godot 4.0

Eu afirmei duas vezes aqui que não dava para assar lightmap porque o Godot 4.0
não desdobra UV2 em tempo de execução. **Errado.** Sondado no motor deste
projeto:

| | |
|---|---|
| `BoxMesh.add_uv2` | existe (todo o prédio é `BoxMesh`) |
| `ArrayMesh.lightmap_unwrap()` em runtime | existe e **funciona** (erro=0, gera UV2) |
| `LightmapGI` / `LightmapGIData` | existem |
| `LightmapGI.bake()` exposto a script | **não** — assar é ação do editor |

Ou seja: o caminho do TrackMania está aberto, com uma condição. O que o TMNF
faz no "ultra" é calcular um lightmap por mapa e guardá-lo comprimido no
arquivo do mapa, com cache local em resolução cheia; a conta leva ~15–20 min
por mapa. É assar uma vez e salvar, não simular a cada abertura.

Para fazer igual aqui: salvar o prédio procedural como cena uma vez, assar no
editor, versionar o `LightmapGIData` e atribuí-lo em runtime. Não é pequeno —
briga com o fato de o mundo nascer em código — mas é possível, e a sonda acima
diz exatamente quais peças existem.

### Proposta de andares: quase tudo já está no jogo

| pedido | situação |
|---|---|
| cômodo com escada é permanente | já: `is_main`/`is_service` mantêm os dois níveis no vão |
| andar some quando se está em outro | já: `update_floor_culling` |
| escadas continuam ao esconder o andar | já: o nó `staircases` nunca é escondido |
| de fora, luzes de janela e corredor acesas | verificado: 25 de 25 lâmpadas acesas da rua (o vidro não barra o raio) — ver `.local/janela-rua.png` |
| renderizar o exterior só onde há janela | **novo, e é o que paga** |

Medido escondendo `architecture` (o exterior) com o jogador dentro:

| | exterior visível | exterior escondido |
|---|---|---|
| corredor | 90,0 fps | **174,3 fps** |
| recepção | 82,8 fps | **143,2 fps** |

### Multithread: medido, não há o que mover

A oclusão de luz custa **0,2–0,5 ms de um quadro de ~7 ms** (3 a 7%). Mesmo
movida para outra thread, o teto do ganho é meio milissegundo. O custo está em
draw call (27 mil no corredor, 46 mil na rua), que thread de GDScript não
submete, e `thread_model=2` derruba o jogo no Godot 4.0.

**Validado:** as sondas e medições acima. **Não validado:** nada foi
implementado nesta entrada.

## 2026-11-07 — Claude — O culling de andar não cullava nada (corrigido)

A observação do usuário — "isso também impede o vazamento de luz entre
andares" — levou à verificação que achou o furo: **o culling de andar entregue
no dia 28/10 nunca escondeu coisa alguma.**

`tag_upper_layer` fazia `child.layers |= UPPER_LAYER`, deixando a malha em
`1 | 8 = 9`. A câmera do jogador sempre carrega o bit 1, então tirar o bit 8 da
máscara não mudava nada. Todas as vezes em que medi "upper=OFF" eu estava
lendo um bit sem efeito.

Correção em três partes, cada uma descoberta pela anterior:

1. `layers = UPPER_LAYER | CCTV_LAYER` (12) em vez de `|= UPPER_LAYER`. A
   camada 1 tem de sair para a máscara mandar; a do CCTV entra para a CAM-04
   continuar enxergando o andar.
2. O valor errado **foi parar salvo em `game/scenes/cenario_editavel.tscn`** —
   178 malhas com `layers = 9` gravadas no disco, de quando alguém salvou a
   cena no editor com o código antigo rodando. A etiquetagem passou a aceitar
   também esse valor.
3. A cenografia autorada entra no `upper` depois do `_ready`, então uma
   etiquetagem só não alcançava nada disso. Agora reetiqueta nos quadros 30,
   120 e 300.

Depois: 211 malhas em `layers = 12`, e com o bit desligado restam **1 visível
em vez de 178**.

| corredor térreo | malhas do andar visíveis | fps |
|---|---|---|
| 2º andar renderizado | 178 | 93,7 |
| 2º andar cullado | 1 | 97,6 |

**O ganho de FPS é pequeno (4%)** — o andar de cima são 211 das 4422 malhas, e
as 8 lâmpadas dele já eram apagadas pela oclusão por linha de visão. O valor do
culling de andar é o que o usuário apontou: **vazamento**. Comparando
`.local/bit-andar-on.png` com `bit-andar-off.png`, com o andar renderizado a
parede direita e o relógio ficam lavados; cullado, ficam limpos. Sutil, mas é
luz que atravessa laje — e com a sombra do cenário desligada por padrão, é a
única coisa que segura isso.

**Padrão de bug que já apareceu três vezes neste projeto:** o mundo não está
pronto quando o `_ready` termina. Lista de sombra estática, etiquetagem de
camada e preferências — os três erraram por isso. Quem for mexer em coleta de
nós aqui: colete depois, em quadro posterior, não no `_ready`.

**Validado:** números e capturas acima; `check` limpo; as dez suítes passam.
**Não validado:** o jogo em movimento subindo e descendo a escada.

### Complemento — os objetos do andar também não eram cullados

Pergunta do usuário, e estava certa de novo. Com o andar cullado, **786 malhas
acima de 3,2 m continuavam sendo desenhadas**, porque a etiquetagem ia pelo pai
e porta, placa, luminária e objeto interativo do segundo andar são criados pelo
**mundo**, não dentro do nó `upper`.

A regra passou a ser altura, não parentesco: o térreo termina em y = 4,20, os
objetos interativos do segundo andar vivem entre 5,20 e 7,20, então
`UPPER_SLAB = 4.35` separa limpo. Escadaria e exterior ficam de fora da regra
por decisão: escada é cômodo permanente, fachada é o que se vê da rua e pela
janela.

| acima da laje, ainda desenhado | antes | depois |
|---|---|---|
| objetos interativos (`interactable.gd`) | 70 | **1** |
| portas (`door.gd`) | 101 | 11 (todas do térreo, y ≤ 4,21) |
| placas (`aged_sign.gd`) | 130 | 40 (todas do térreo, y ≤ 4,29) |
| escadaria | 327 | 327 (de propósito) |
| exterior + fachada | 271 | 271 (de propósito) |

Suportes de câmera ficam na camada 2 (só-do-jogador) de propósito; acima da
laje agora vão para `UPPER_LAYER` sozinha — somem com o andar e continuam fora
do próprio feed do CCTV. As malhas do andar ficam em `UPPER_LAYER | CCTV_LAYER`
(12), e a câmera do CCTV tem máscara 5: `12 & 5 = 4`, então a CAM-04 continua
enxergando o segundo andar.

**Validado:** contagens acima; `check` limpo; as dez suítes passam.
**Não validado:** a CAM-04 em imagem depois desta mudança — a captura que
tenho é anterior; o raciocínio de máscara acima é dedução, não foto.

## 2026-11-07 — Claude — Feed do CCTV sob demanda, 3D parado no terminal, alcance nos objetos

Três pedidos do usuário, todos medidos antes de implementar (recepção):

| | fps |
|---|---|
| A hoje: feed todo quadro, 640x360 | 74,3 |
| B feed a 6 Hz | 158,4 |
| C 6 Hz + 320x180 | 179,7 |
| D feed parado | 204,4 |
| E terminal fechado (referência) | 79,0 |
| F 3D do jogador parado com o terminal aberto | 109,5 |

| Arquivo | O quê |
|---|---|
| `computer.gd` | `atualizar_feed()`: terminal aberto = ao vivo em 640x360; fechado = 6 Hz em 320x180; sem energia = parado. Não encosta no feed durante fita, que é do `recording_player` |
| `chapter_world.gd` | `update_floor_culling` zera o `cull_mask` do jogador enquanto o terminal está aberto — o overlay é opaco e cobre a tela |
| `light_culling.gd` | `apply_prop_range()`: malha com AABB < 0,8 m ganha `visibility_range_end = 14 m` com 2 m de fade |

O alcance de 14 m atende de uma vez o "objetos só quando está próximo" da
escadaria e o LOD: parede, piso, escada e luminária não entram no critério, só
o que é miúdo. São **1829 objetos**, e o corte é do motor, sem custo por quadro.

Estado do jogo como ele abre, medido com as preferências zeradas:

| | fps |
|---|---|
| recepção | **244,2** |
| corredor | **235,0** |
| escadaria | **239,1** |
| calçada | **180,0** |

Para comparar: a recepção estava em 34 fps quando esta investigação começou.

**Validado:** números acima; `check` limpo; as dez suítes passam; a recepção em
imagem continua com planta, balcão, relógio e corredor no lugar
(`.local/final-recepcao.png`). **Não validado:** o pop-in dos objetos a 14 m em
movimento, e a CAM-04 em imagem depois das mudanças de camada e resolução.

### Correção — tela preta ao sair das câmeras, e o alcance que não valia com sombra

Dois defeitos relatados pelo usuário, dos dois eu fui o autor na entrada acima.

**1. Tela preta ao sair do terminal.** `update_floor_culling` calculava a
máscara nova a partir da máscara atual (`mask | bit` / `mask & ~bit`). Zerada
para o terminal, ela nunca mais voltava: `0 & ~8` continua 0. Agora a máscara
é guardada em `saved_cull_mask` antes de zerar e devolvida inteira na saída —
inteira de propósito, porque o desconforto mexe no bit da mão por conta
própria e não pode ser atropelado. Verificado: 19 → 0 no terminal → 19 ao
sair, e a sala volta em imagem (`.local/saiu-do-terminal.png`).

**2. O alcance dos objetos não era aplicado com a sombra do cenário ligada.**
Verdade: `apply_prop_range` morava dentro da varredura que só rodava quando a
sombra estava desligada. Com a opção ligada, zero objetos recebiam alcance.
A varredura passou a rodar nos dois casos; o que depende da opção é só o
`cast_shadow`. Verificado: com a sombra LIGADA, 1829 objetos com alcance — o
mesmo número de antes.

Na mesma passada, um cuidado que faltava ficar explícito: só malha de cenário
recebe alcance. Porta e objeto da história são classificados como dinâmicos e
nunca somem por distância — uma porta desaparecendo a 14 m esconderia caminho.

**Validado:** os dois casos acima com o jogo rodando; `check` limpo; as dez
suítes passam. **Não validado:** o pop-in a 14 m em movimento.

### Correção — a oclusão apagava luz com a área dela à vista

Dois defeitos no critério, ambos relatados pelo usuário e ambos confirmados.

**1. Os pontos de amostra nasciam dentro da parede.** A caixa do volume
iluminado é recortada por raio, então cada canto dela fica *exatamente* sobre
a superfície de uma parede. Mirar nos cantos fazia o raio bater nessa parede
um triz antes de chegar, e a lâmpada apagava mesmo com o jogador embaixo dela.
Agora a caixa encolhe 0,5 m antes de virar amostra, a posição da própria
lâmpada entra na lista e os centros das seis faces também — é no chão e na
parede que o facho aparece.

**2. O vidro barrava o raio.** As vidraças são criadas com colisão
(`world.box(..., "glass", true)`), então a oclusão tratava janela como parede:
olhando a entrada de dentro da recepção, a rua apagava. Os corpos de vidro
passaram a ser marcados com `set_meta("transparente")` e o raio atravessa até
três vidraças antes de desistir. O vidro continua barrando o jogador.

Com o jogador na entrada, olhando para a rua:

| lâmpada | antes | depois |
|---|---|---|
| marquise (0, 3, 8) | apagada | **acesa** |
| marquise (0, 3, 14) | apagada | **acesa** |
| estacionamento (±11, 5, 28) | apagadas | **acesas** |
| total aceso na vista | 1 de 25 | **4 de 25** |

Custo do teste: 0,013 ms por lâmpada, igual ao de antes — os saltos de vidro
são raros.

### O outro sintoma não é luz: é geometria

"No corredor do 2º andar, olhando na direção da entrada, o FPS cai muito."
Confirmado, e a causa não é a oclusão de luz:

| mesmo ponto do 2º andar | lâmpadas acesas | draw calls | fps |
|---|---|---|---|
| olhando para a entrada | 1 | 9299 | 70,6 |
| olhando para o fundo | 0 | 4911 | 200,0 |

Mesma quantidade de luz, **o dobro de draw calls**. Olhando no eixo longo do
prédio, o frustum pega o andar inteiro mais a recepção, e nada disso é
ocluído: o Godot não sabe que há parede no caminho.

Entrou um gatilho para o exterior (`update_exterior`): sem nenhuma vidraça no
campo de visão, a fachada e o estacionamento somem. Ele **não** dispara nessa
vista, e com razão — há 30 vidraças no prédio e **16 delas estão dentro do
frustum** ali. A área não é "sem janela" do ponto de vista do renderizador.

O que resolveria é oclusão de verdade, a ideia da primeira mensagem desta
conversa. Sondado agora: `OccluderInstance3D` e `BoxOccluder3D` existem neste
Godot 4.0 e **montam em runtime sem bake** — eu havia descartado isso por
achar que exigia assar. A configuração
`rendering/occlusion_culling/use_occlusion_culling` está `false`. Seria pôr um
`BoxOccluder3D` dentro de cada parede estrutural e laje, o que o `box()` já
poderia fazer sozinho quando o `kind` é parede.

**Validado:** números acima; `check` limpo; as dez suítes passam.
**Não validado:** o ganho da oclusão por occluder — nada foi medido ainda.

## 2026-11-07 — Claude — Occlusion culling: parede volta a esconder o que está atrás

Era a ideia da primeira mensagem desta conversa, e eu a tinha descartado por
achar que exigia bake. Exigia não: `BoxOccluder3D` monta em runtime.

| Arquivo | O quê |
|---|---|
| `game/project.godot` | `occlusion_culling/use_occlusion_culling=true` |
| `chapter_world.gd` | `box()` cria um `OccluderInstance3D` quando o `kind` é estrutural (parede, laje, teto, piso, fachada) e as duas maiores medidas passam de 1,6 m |

São **103 occluders** para 4422 malhas. A caixa do occluder encolhe 12 cm em
relação à parede: maior que a parede, ele esconderia o que aparece na quina.

| vista | sem oclusão | com oclusão |
|---|---|---|
| **2º andar olhando para a entrada** (o sintoma relatado) | 70,4 fps / 9299 draws | **107,3 fps / 7727 draws** |
| recepção | 133,2 | 147,9 |
| corredor | 153,5 | 158,0 |
| 2º andar olhando para o fundo | 200,0 | 205,2 |
| calçada | 61,7 | 64,1 |

Limiar de 1,0 m foi testado e descartado: 137 occluders em vez de 103 e
exatamente os mesmos 7727 draw calls. Os 34 occluders pequenos a mais não
escondiam nada e só custavam CPU.

**Validado:** números acima; o corredor do 2º andar continua inteiro em imagem
(`.local/occ-2andar-entrada.png`); `check` limpo; as dez suítes passam.
**Não validado:** o jogo em movimento — occluder mal dimensionado aparece como
geometria piscando na quina da parede, e isso só se vê andando.

### Sombra que cai com a distância

Pedido: resolução de sombra e de luz caindo com a distância. O Godot 4.0 não
expõe resolução por lâmpada — o atlas de sombra distribui as lâmpadas pelos
quadrantes sozinho, e trocar o tamanho do atlas (4096 → 2048) já havia sido
medido aqui como zero. O que resta é o corte binário, e foi o que entrou.

Medido antes de implementar:

| vista | hoje | sem sombra além de 10 m | luz apagada além de 10 m |
|---|---|---|---|
| 2º andar p/ entrada (1 lâmpada acesa) | 110,1 | 111,6 | 110,8 |
| entrada vista de dentro (4 acesas) | 67,7 | **80,0** | 66,9 |
| recepção, sombra do cenário ligada | 159,4 | 158,1 | 158,0 |

Só paga onde há lâmpada distante no campo de visão, e o que paga é tirar a
**sombra**, não a luz: apagar a luz distante não rendeu nada e escureceria a
rua que o jogador está olhando — exatamente o defeito que acabei de corrigir.

Implementado em `light_culling.gd`: `SHADOW_RANGE = 14 m`, medido contra a
câmera do jogador e a do CCTV. A lâmpada além disso continua acesa e para de
projetar. Depois: entrada de dentro com 4 acesas e só 2 projetando, **80,6
fps**.

Desligar a oclusão no menu devolve tudo, sombra das distantes inclusive — quem
desliga quer o estado original, não um meio-termo.

**Validado:** números acima; `check` limpo; as dez suítes passam.
**Não validado:** se a sombra sumindo a 14 m se nota andando em direção a uma
lâmpada.

### Porta fechada agora oclui (e por que a primeira tentativa não funcionou)

Relato: "a porta fechada não está sendo considerada na oclusão". Metade estava
certa. O **raio da oclusão de luz** já respeitava a porta — o colisor sai da
camada 1 só quando ela abre (`set_collision_layer_value(1, not is_open)`). O
que faltava era o **occluder**: a folha não tapava nada, e a sala inteira atrás
dela era desenhada.

Primeira tentativa: occluder pendurado no `pivot`, para girar junto com a folha
e parar de tapar sozinho ao abrir. **Não funcionou** — 5994 draws com a porta
fechada contra 6000 com ela aberta, ou seja, nenhuma diferença. Occluder sob um
nó que gira não é levado em conta.

Segunda: occluder parado no corpo da porta, com `visible` seguindo o estado:

| corredor de frente para a porta da escada | com oclusão | sem oclusão |
|---|---|---|
| porta fechada | **5987 draws** / 160,0 fps | 6606 draws / 155,1 fps |
| porta aberta | 6475 draws / 157,2 fps | 6137 draws |

Fechada, a oclusão passou a poupar 619 draw calls (eram 141 antes do occluder
de porta). E aberta ela desenha mais que fechada, que é o comportamento certo:
com a porta aberta se vê a escadaria.

Porta envidraçada não recebe occluder — através dela se vê.

**Validado:** números acima; `check` limpo; as dez suítes passam.
**Não validado:** se a folha some um quadro antes da hora ao abrir, já que o
`visible` do occluder troca no início da animação e não no fim.

### O vazamento na porta de pessoal: a oclusão estava desligada no perfil

Relato: luz vazando na porta de PESSOAL / PLANTÕES, "então a oclusão não
funciona". Checadas **as 14 portas: todas fechadas**, e o colisor de porta
fechada já barra o raio. O problema era outro.

`.local/AppData/Godot/app_userdata/NIGHTSHIFT/settings.cfg` tinha
`light_culling=false` e `static_shadows=true` — alguém desligou a oclusão pelo
menu de pausa. Com ela desligada, as 25 lâmpadas ficam acesas o tempo todo.

Medido no corredor do 2º andar, de frente para aquela porta:

| | lâmpadas iluminando o jogador |
|---|---|
| como estava no perfil (oclusão off) | **25 de 25** |
| mesma config, oclusão ligada | **0 de 25** |

Não há defeito na oclusão nesse ponto: com ela ligada nenhuma lâmpada alcança
o corredor. O arquivo de preferências não foi tocado — é escolha do jogador.

### Lâmpada que só o CCTV vê sai da vista do jogador

Encontrado no caminho: `cameras()` juntava jogador e câmera de segurança num
teste só, então uma lâmpada visível **apenas para o CCTV** continuava acesa
para os dois. Com a sombra do cenário desligada, ela atravessa parede na vista
do jogador.

Agora o teste é separado: visível para o jogador → camada original; visível só
para o CCTV → camada 4 (a do CCTV). A CAM-04 continua alimentada e o jogador
não recebe a luz. A camada original de cada lâmpada é guardada no `build()`,
porque as do segundo andar já vivem em `UPPER_LAYER | CCTV_LAYER`.

**Validado:** contagens acima; `check` limpo; as dez suítes passam.
**Não validado:** o caso em que a separação dispara (lâmpada visível só pela
CAM) não apareceu nas medições — a troca de camada está escrita e compila, mas
não foi vista em imagem.

## 2026-11-07 — Claude — Cone de luz mais largo e exportador para assar

### Ângulo da verificação de luz

O teste usava só o frustum, que é estreito demais para luz: lâmpada logo fora
do canto da tela ainda ilumina o que está na tela, e apagava. Agora aceita um
cone de `fov/2 + 40°` (`extra_angulo`, ajustável).

| vista | frustum puro | cone +40° |
|---|---|---|
| recepção | 1 lâmpada / 68,8 fps | **4 lâmpadas / 69,4 fps** |
| calçada | 4 lâmpadas / 34,2 fps | 6 lâmpadas / 29,5 fps |

Na recepção o ganho de luz é de graça. Na calçada custa, porque as duas
lâmpadas a mais projetam sombra — e essa medição foi feita com a **sombra do
cenário ligada**, que é a configuração salva no perfil.

### Exportador: `tools/godot.ps1 -Mode export`

`game/scripts/scene_export.gd` roda o mundo, espera 400 quadros (o cenário não
está pronto no `_ready`) e grava a parte **estática** como cena, com UV2 e
`gi_mode = STATIC`, mais as 35 luzes e um nó `LightmapGI` já no lugar. É só
abrir e apertar Bake.

Resultado: **3558 malhas, 35 luzes, 0 malhas sem UV2.** `BoxMesh.add_uv2`
resolveu o prédio inteiro; o resto passou pelo `lightmap_unwrap`.

Dois erros meus no caminho, os dois de tamanho:
- gravar em `.tscn` (texto) produziu um arquivo de **2,35 GB**, porque cada
  malha vira array escrito por extenso. Passou para `.scn` binário.
- cada cópia carregava a sua própria malha preparada; agora são reaproveitadas
  por recurso de origem.

Mesmo assim são **425 MB**, então `game/scenes/bake/` entrou no `.gitignore`:
é artefato intermediário. O que deve ser versionado é o `LightmapGIData`
assado a partir dele.

**Validado:** a cena é gerada e o exportador relata 0 malhas sem UV2; `check`
limpo; as dez suítes passam. **Não validado:** o bake em si — não abri o editor
nem apertei Bake, então não sei quanto tempo leva nem como fica.

### O bake precisa do prédio aceso — e a luz precisa ser marcada

Duas coisas que faltavam no exportador, as duas descobertas pelo pedido de
"assar com as luzes completas":

1. **No Godot 4 a luz nasce `BAKE_DYNAMIC`**, ou seja, o lightmap a ignora. Sem
   `light_bake_mode = BAKE_STATIC` o bake sairia só com a luz ambiente — nada
   de facho nem de sombra projetada. Agora toda luz exportada é marcada.
2. **O estado exportado era o do capítulo 1:** corredor sem energia, ritmo
   piscando as lâmpadas e a oclusão apagando o que a câmera não vê. O que
   fosse assado seria o prédio meio apagado. Antes de coletar, o exportador
   agora liga a energia, desliga a oclusão, religa a sombra do cenário, para o
   `_process` do mundo (o ritmo reescreve `visible` todo quadro) e acende tudo.

Conferência impressa pelo próprio exportador: **35 luzes acesas, 35 marcadas
para assar**, 3558 malhas, 0 sem UV2.

**Porta fica de fora do bake de propósito.** Ela é classificada como dinâmica,
e assar a sombra de uma porta fechada deixaria a marca dela no chão mesmo com
a porta aberta.

**Validado:** a conferência acima; `check` limpo; as dez suítes passam.
**Não validado:** o bake. Falta abrir `game/scenes/bake/predio.scn` no editor,
selecionar o nó `LightmapGI` e apertar Bake Lightmaps.

## 2026-11-07 — Claude — O bake rodou

Feito pilotando o editor: abri `res://scenes/bake/predio.scn`, filtrei a
árvore por "Lightmap" (achar o nó entre 3558 malhas de outro jeito não é
viável), selecionei o `LightmapGI` e disparei "Gerar Mapas de Iluminação",
salvando em `scenes/bake/predio.lmbake`.

Durante o bake o editor foi a **7,9 GB de RAM** e ficou sem responder, o que é
o comportamento normal da operação. Levou menos de 10 minutos em qualidade
baixa.

Resultado, lido do arquivo e não da interface:

| | |
|---|---|
| recurso | `LightmapGIData` |
| malhas com fatia no lightmap | **3558 de 3558** |
| atlas | 2048x1024, 7 camadas |
| arquivos | `predio.lmbake` (317 KB) + `predio.exr` (226 KB) |

Nenhuma malha ficou de fora. O `.gitignore` passou a excluir só o
`predio.scn` (425 MB, regerável pelo exportador); o resultado do bake, que são
540 KB somados, é versionado.

**Validado:** a leitura do `.lmbake` acima. **Não validado, e é o que falta
para isto virar jogo:** o lightmap está preso à cena exportada, e o jogo
constrói o prédio em código. Usá-lo de verdade exige o jogo carregar essa cena
em vez de montar as malhas, ou casar as fatias do atlas com as malhas criadas
em runtime — é um passo grande, de outra conversa. Também não olhei o
resultado em imagem: o editor ficou num estado confuso depois de eu fechar um
gerenciador de projetos que abri por engano, e preferi ler o arquivo a chutar
pela interface.

## 2026-11-07 — Claude — Tela de qualidade de luz e sombra, e painel que não vaza

### Um controle para cada ajuste

Tudo o que era constante no código virou preferência salva, com controle em
Configurações → Qualidade de luz e sombra:

| controle | o que mexe | padrão |
|---|---|---|
| Oclusão de lâmpadas | `light_culling.enabled` | ligada |
| Oclusão por parede (occluder) | `use_occlusion_culling` do viewport | ligada |
| Sombra do cenário | `cast_shadow` das 3737 malhas de cenário | desligada |
| Lâmpada projeta sombra até | `shadow_range`, 4–40 m | 14 m |
| Objetos pequenos somem além de | `prop_range`, 6–40 m | 14 m |
| Folga do campo de visão da luz | `extra_angulo`, 0–80° | 40° |
| Atualização do feed do CCTV | `feed_hz`, 1–30 Hz | 6 Hz |

Mais um botão "Restaurar padrões". Verificado que cada um chega ao nó pelo
caminho real (`update_setting`): mudar o alcance dos props para 30 m
reetiquetou as 1829 malhas em cena.

### O bake é estado, não botão — e o motivo é técnico

`LightmapGIData` expõe `get_user_path`, `add_user` e `clear_users`, mas **não
devolve a escala de UV nem a fatia do atlas de cada usuário**. Sem esses dois
números não há como reapontar o mapa assado para as malhas que o jogo cria em
código. Então a tela mostra o estado ("Bake em disco: 3558 malhas no mapa.
Ainda não é usado em jogo") em vez de um botão que não faria nada.

Para o bake virar jogo de verdade, o caminho é o jogo carregar a cena
exportada no lugar de montar as malhas estáticas — mudança de arquitetura.

### Interface que não ultrapassa a tela

Relato: "todos objetos sempre se adapta a tela (algum ultrapassa dependendo da
resolução)". Era real e era geral, não só da tela nova: `panel` é um
`PanelContainer`, que **cresce até caber o conteúdo** — uma tela com muitos
controles passava da borda e saía do monitor.

Duas correções no painel, valendo para todas as telas do menu:
- um `ScrollContainer` entre a margem e a coluna: o painel para no tamanho das
  âncoras e o conteúdo rola;
- `autowrap` nos rótulos dentro da coluna: frase longa quebra linha em vez de
  empurrar a largura.

Conferido nas quatro telas do menu em três resoluções:

| | 1280x720 | 1024x600 | 800x600 |
|---|---|---|---|
| qualidade de luz | cabe | cabe | cabe |
| desconforto | cabe | cabe | cabe |
| controles e vídeo | cabe | cabe | cabe |
| configurações | cabe | cabe | cabe |

**Validado:** a tabela acima, medida comparando posição e tamanho do painel
com o viewport; a captura `.local/tela-luz.png` mostra a barra de rolagem;
`check` limpo; as dez suítes passam. **Não validado:** rolar a tela com o
mouse em jogo.

**Aviso:** apaguei o `settings.cfg` do perfil de teste ao final — ele tinha
valores que os meus próprios testes escreveram. O jogo volta a abrir com os
padrões da tabela acima, com a oclusão ligada.

### Câmera dentro do volume da lâmpada: acesa, sem perguntar

Pedido: "se a hitbox das lâmpadas for vista de dentro dela para fora dela
mantenha ela ligada". Entrou como primeira condição do teste, antes de
qualquer raio: `volumes[index].has_point(camera.global_position)`.

O motivo é que o teste anterior podia falhar justamente onde a luz mais
importa. Com o jogador parado sob o facho, os pontos de amostra caem atrás da
câmera ou contra o teto, e a lâmpada apagava com ele dentro da própria poça de
luz. Estar dentro do volume já é a resposta: a luz chega ali por definição,
mesmo com o bulbo escondido atrás de luminária ou viga.

| ponto | lâmpadas acesas | com a câmera dentro do volume |
|---|---|---|
| sob a marquise, olhando para a rua | 6 | 3 |
| recepção, de costas para a lâmpada | 6 | 4 |

Custo: 0,029 ms por lâmpada, 0,2 ms por quadro com a fatia de 7 — é um teste
de ponto em caixa, mais barato que o raio que ele evita.

**Validado:** números acima com o jogo rodando; `check` limpo; as dez suítes
passam. **Não validado:** em movimento, atravessando a borda do volume.

## 2026-11-09 — Claude — Auditoria das luzes repetidas e abajur sem lâmpada

### Nenhuma das 8 repetições é acidente

Auditadas as 35 luzes pontuais, agrupando por posição (0,3 m de tolerância).
Há 8 pares no mesmo ponto, e **todos são de propósito**:

| onde | par | veredito |
|---|---|---|
| (0, 1, -13) | `memesis.gd` + `memesis_corpo.gd` | dois sistemas do mesmo vulto, cada um com seu brilho |
| escadaria, 3 pontos | `SpotLight3D` + `OmniLight3D` do `folded_stairs.gd` | facho mais preenchimento; padrão de iluminação, não duplicata |
| 2º andar, 4 salas | teto (`e=0,9`) + emergência vermelha (`e=0,4`, `visible = false`) | duas luzes diferentes no mesmo lugar |

Nenhuma delas projeta sombra, então nenhuma estava custando passada. Não mexi
em nada.

**Achado de brinde:** as 4 luzes de emergência do segundo andar **nunca
acendem** — `apply_state()` as põe em `visible = false` e nenhum outro trecho
as liga. São cenário para um recurso que não existe ainda. Invisível não
custa render, então ficam; quem for escrever o blecaute já tem elas prontas.

### Abajur de mesa deixou de ser luz

A luminária articulada da sala de segurança tinha uma `OmniLight3D` real
(alcance 2 m, energia 0,55). Virou `desk_glow()`: uma esfera de 4 cm,
emissiva, sem sombra, com energia 1,8 — acima do limiar de glow do ambiente
(1,1), então o bloom pega. Não ilumina o cômodo.

O ponto foi posicionado pela caixa real do modelo (`x -7,45..-7,05,
y 1,08..1,73, z -1,53..-1,17`): na primeira tentativa eu chutei e ele ficou
flutuando 12 cm à frente do abajur, solto no ar.

O material entra no registro de energia junto com as outras superfícies
emissivas, então apaga no blecaute como o resto. Luzes pontuais: 35 → 34.

**Validado:** a auditoria, a contagem e a captura `.local/abajur.png`, onde o
ponto está na cabeça do abajur; `check` limpo; as dez suítes passam.
**Não validado:** se o halo do bloom está do tamanho que você quer — o
ambiente tem `glow_intensity` baixo de propósito, e o que dá para subir sem
mexer no global é a energia da emissão.

### Correção da entrada acima: as luzes repetidas projetam sombra, sim

Na auditoria eu escrevi que "nenhuma delas projeta sombra, então nenhuma
estava custando passada". **Está errado.** Eu li o estado em tempo de
execução, já depois da oclusão ter desligado a sombra daquelas lâmpadas
naquele instante — não o que está escrito no código.

O que está autorado:

| | sombra no código |
|---|---|
| vulto, as duas (`memesis.gd`, `memesis_corpo.gd`) | não, documentado |
| escada de serviço: facho (`folded_stairs.gd:130`) | **sim** |
| escada de serviço: rebatida (`:143`) | **sim** |
| 2º andar: teto (`second_floor.gd:130`) | **sim** |
| 2º andar: emergência | não, e nunca acende |

Os três pares da escada de serviço são **seis luzes com sombra**, e custam
quando estão à vista. Lição para quem auditar daqui em diante: ler o valor em
jogo mede o efeito da oclusão, não a intenção do cenário. Para saber o que foi
autorado, leia o código.

O motivo de cada par, lido no código e não deduzido:

- **Vulto:** são duas criaturas alternativas, não uma com duas luzes. Cada uma
  traz seu brilho porque névoa não acende parede. As três nascem escondidas
  (`figure.hide()` e companhia) e o F5 escolhe uma, então os brilhos nunca
  estão acesos juntos.
- **Escada:** facho da arandela mais uma rebatida curta que acende a parede da
  própria luminária. Substituiu um omni de alcance largo que vazava pelos dois
  lances. Pulsam juntas no ritmo do reator, senão o fill sustenta o ambiente
  justo na batida em que o facho cai.
- **Segundo andar:** teto e emergência vermelha no mesmo ponto de cada sala.

**Candidato a otimização que sobrou:** a rebatida da escada tem 3,8 m e
energia 0,35 e mesmo assim projeta sombra. Fill quase nunca precisa. Tirar das
três corta metade das passadas da escada de serviço — mas aquela iluminação
foi afinada à mão, então é decisão de arte, e não foi medida nem mexida.

### Medido: tirar a sombra da rebatida da escada rende 4%, e não vale

As três rebatidas estão em (-14, 6.1, -8.9 / -4.3 / 1.9), alcance 3,8 m,
energia 0,35. Medido com a oclusão ligada, forçando a sombra delas a cada
quadro:

| vista | como está | rebatida sem sombra |
|---|---|---|
| escada, patamar alto | 117,0 fps (10 luzes com sombra) | 121,1 fps (7) |
| escada, piso de baixo | 227,7 fps (10) | 240,0 fps (7) |

**3,5% e 5,4%.** Eu havia especulado "metade das passadas da escada"; está
errado, e o motivo é que a oclusão por linha de visão já limita quantas
lâmpadas ficam acesas de uma vez — a conta que a rebatida acrescenta é pequena
porque a cena ali não é limitada por sombra.

Recomendação: **não mexer**. Quatro por cento não paga alterar iluminação
afinada à mão, com comentário no código explicando a escolha.

**Cuidado para quem for repetir a medição:** as capturas que tirei (`.local/
fill-escada-*.png`) **não servem** para comparar o visual. As duas lâmpadas
pulsam no ritmo do reator e os dois quadros caíram em fases diferentes do
pisca — a imagem "sem sombra" saiu mais escura, que é o contrário do efeito
esperado. Para comparar imagem é preciso congelar o `_process` do mundo na
mesma fase.

Detalhe que se repetiu: as rebatidas não foram encontradas por nome
(`ServiceWallFixture*` não existe mais na árvore montada) e sim pela
assinatura — omni de fill que divide o pai com um spot. E, de novo, o
`shadow_enabled` lido em jogo vinha `false` por causa da oclusão, não do
cenário.

**Validado:** os números acima. **Não validado:** o efeito visual, pelo motivo
acima.

## 2026-11-09 — Claude — Props importados não pegavam alcance, e 15 texturas sem mipmap

Relato: "objetos como extintor e outros não estão ficando lod negativo nem
textura reduzindo". São dois defeitos diferentes e ambos eram reais.

### 1. Eu media a malha, não o objeto em cena

`apply_prop_range` usava `mesh.mesh.get_aabb()`, que é a caixa do **recurso**,
antes da escala do nó. Modelo importado vem com a escala no nó, então a conta
dava o tamanho errado:

| | malha | em cena |
|---|---|---|
| arbusto `shrub_01_a` | 2,63 m | **0,33 m** |
| extintor | 0,80 m | 0,74 m |

O arbusto ficava de fora por "ser grande", medindo 33 cm no jogo. E o extintor
caía exatamente no limiar de 0,8 m.

Corrigido: a medida passou a ser `(global_transform * aabb).size`, e o limiar
subiu para 1,2 m. Malhas com alcance: **1830 → 2359**. A vassoura (1,45 m)
continua de fora, que é o certo.

### 2. Quinze texturas estavam sem mipmap

Sem mipmap a textura não reduz com a distância — ela faz cintilação em vez de
suavizar. Do projeto, 168 arquivos tinham mipmap e **15 não**: o conjunto de
livros, o banco de madeira, os braços do jogador, duas fotos do Mêmesis e dois
mapas de rugosidade. As do extintor já tinham, então aquele objeto específico
só sofria do defeito 1.

Ligado `mipmaps/generate=true` nos 15 e reimportado. Agora são 183 de 183.

Vale registrar por que eles ficaram para trás: o Godot só converte textura
para ajuste 3D quando vê ela usada em 3D, e eu vinha **revertendo** essa
conversão nas últimas rodadas, achando que era sujeira que o editor fazia.
Era, em parte, o motor tentando consertar isto.

**Validado:** contagens acima; nenhum `.import` sem mipmap restante; `check`
limpo; as dez suítes passam. **Não validado:** o efeito em tela, de longe.

## 2026-11-10 — Claude — Exterior preto na entrada, e sala preta vista da porta

Dois relatos, três causas, todas reproduzidas antes de mexer.

### 1. O exterior sumia colado na porta da recepção

A porta de entrada é a **única envidraçada** do prédio
(`chapter_world.gd:420`), e o vidro dela é a própria folha da porta, não um
`box(..., "glass")`. Então ela nunca entrou na lista de vidraças, e o gatilho
do exterior — "sem vidraça no quadro, esconde a fachada" — escondia tudo
exatamente onde o jogador estava olhando para fora.

Duas correções:
- a porta envidraçada passou a se marcar como `transparente`: vira vidraça e
  deixa o raio da oclusão atravessar, que é o certo para vidro;
- o ponto de teste da vidraça passou a ser o **centro do colisor**, não a
  origem do corpo. A porta nasce no chão, e um ponto no pé do jogador cai fora
  do campo de visão mesmo com a porta inteira à frente dele;
- vidraça a menos de 3 m conta independente do ângulo: colado no vidro ele sai
  do cone de visão, e era por isso que o defeito aparecia num ponto tão
  específico.

| jogador a | antes | depois |
|---|---|---|
| 2,0 m da porta | exterior escondido | visível |
| 1,0 m | escondido | visível |
| 0,4 m | escondido | visível |

### 2. A sala ficava preta até eu entrar

Também duas causas distintas.

**A lâmpada:** o volume iluminado é recortado pelas paredes, então, de fora,
a lâmpada e todos os cantos da caixa ficam atrás da parede — nenhum ponto de
amostra passava. Agora entram como amostra o ponto do volume mais próximo do
olho, uma grade no piso (a poça de luz é o que se vê pelo vão) e **o próprio
vão de cada porta aberta que dá para aquele volume**. Verificado: a lâmpada do
arquivo passou de apagada para acesa com a porta aberta, sem entrar na sala.

**Os objetos:** não é defeito. `prop_range` estava em **6 m**, o mínimo do
controle, e da porta quase tudo da sala está além disso. Da mesma posição:
2054 objetos fora de alcance com 6 m contra 1064 com os 14 m do padrão.

Custo do teste de lâmpada subiu de 0,029 para **0,050 ms** por lâmpada, 0,35 ms
por quadro com a fatia de 7 — cerca de 5% de um quadro de 7 ms.

**Validado:** as três distâncias na entrada, o estado da lâmpada do arquivo e
as duas contagens de objetos, tudo com o jogo rodando; `check` limpo; as dez
suítes passam. **Não validado:** em tela, andando — a captura que tirei do vão
pegou o corredor, não o interior da sala.

**Limite conhecido:** lâmpada muito fora do eixo da porta (a do arquivo em
x=5, com a porta em x=2) continua dependendo de o vão estar no volume dela.
Se não estiver, ela só acende ao entrar.

### O que escondia a sala pelo vão era o occluder — desligado por padrão

Bissecção com a mesma vista da copa, porta aberta, jogador no corredor:

| estado | resultado |
|---|---|
| como estava | sala preta, sem móvel |
| só sem alcance de props | ainda preta |
| só sem oclusão de luz | ainda preta |
| **só sem oclusão por occluder** | **sala inteira aparece** |

A oclusão por `BoxOccluder3D` esconde demais num interior denso: vista de um
vão em ângulo, ela engolia o conteúdo da sala. Aumentar a folga de 12 para
40 cm trouxe o piso de volta mas não os móveis, e abriu um buraco no piso do
corredor — trocar um buraco por outro.

Decisão: **`occlusion_culling` passa a nascer desligada.** Continua como opção,
agora rotulada como experimental no menu, com a folga em 40 cm. O ganho medido
(52% numa vista do 2º andar, 3 a 5% nas outras) não paga geometria sumindo.

### Dez lâmpadas nunca eram cullas

`build()` só aceitava lâmpada com sombra, então as outras dez — entre elas a
do teto da copa — nunca eram apagadas. Com a sombra do cenário desligada, são
exatamente essas que atravessam parede. Agora entram todas, menos as presas
aos vultos, que andam e teriam o volume calculado no lugar errado.

E, pelo mesmo motivo de sempre, `build()` virou idempotente e roda de novo nos
quadros 30/120/300/600: metade das lâmpadas nasce depois do `_ready` do mundo.
A lâmpada da copa era uma delas — por isso aparecia como não gerenciada.

Resultado na copa, que é o caso relatado:

| | lâmpadas acesas | objetos sumidos |
|---|---|---|
| porta aberta, visto do vão | **2 de 2** | **0 de 213** |
| porta fechada, do corredor | **0 de 2** | 0 |

Que é o pedido: com a porta aberta se vê tudo sem entrar, com ela fechada a
sala continua cullada.

**Validado:** a tabela acima e as capturas `.local/copa-*.png`; `check` limpo;
as dez suítes passam. **Não validado:** andando pelo prédio inteiro com a
oclusão por occluder ligada — ela fica como opção e sabidamente tem buracos.

## 2026-11-10 — Claude — Sombra das luzes de fora de volta, e a porta liberando alcance

### Regressão: luz de fora parou de projetar

Causada pela entrada anterior. Ao passar a gerenciar as dez lâmpadas que antes
ficavam fora da oclusão, elas caíram no corte de sombra por distância — e
poste de rua é justamente o que fica longe.

Duas correções:
- a oclusão só pode **tirar** sombra de quem já tinha. O estado autorado é
  guardado em `base_shadow` no `build()`; lâmpada feita sem sombra nunca ganha
  uma;
- o corte passou a somar o **alcance da própria lâmpada**: `shadow_range +
  reach`. Um poste de 17 m de alcance ainda ilumina área visível a 20 m, e
  cortar pela distância nua apagava a sombra da rua inteira.

Verificado da calçada, com a sombra do cenário ligada: os quatro postes do
estacionamento (alcance 17 m, 10 a 15 m do jogador) voltaram a `agora=true`.
Os da escada de serviço, a 24–33 m e com 7 m de alcance, seguem apagados, que
é o certo.

### Porta aberta libera o alcance dos objetos

Pedido: amarrar o gatilho da porta aberta à hitbox de luz **e** à distância de
renderização. A primeira metade já existia (o vão entra como ponto de amostra
do volume). Agora a segunda: enquanto a porta está aberta, os objetos num raio
de 9 m do vão perdem o corte por distância e voltam quando ela fecha.

| copa, objetos sem corte de distância | |
|---|---|
| porta fechada | 125 de 213 |
| porta aberta | **213 de 213** |

São 590 malhas liberadas com as portas abertas do prédio. A conta só é refeita
quando o conjunto de portas abertas muda, então andar não custa nada.

**Um erro no caminho:** a liberação usava `static_meshes`, que é esvaziada
quando a sombra do cenário está ligada — então no modo com sombra ela não
fazia nada (`liberados 0`). Agora há uma lista própria dos objetos com
alcance, válida nos dois modos.

**Validado:** os números acima com o jogo rodando; `check` limpo; as dez
suítes passam. **Não validado:** em tela, com a sombra do cenário ligada.

## 2026-11-10 — Claude — Opção de usar luz e sombra assadas

Eu havia dito que não dava: o `LightmapGIData` não tem getter para a escala de
UV nem para a fatia do atlas de cada malha. **Estava errado** — a propriedade
de armazenamento `user_data` é legível e traz, por usuário, caminho, escala,
fatia e sub-instância. Com isso dá para refazer o vínculo com as malhas que o
jogo monta em código.

| Arquivo | O quê |
|---|---|
| `scene_export.gd` | grava `predio-malhas.json` com a posição de cada malha, na ordem exportada |
| `baked_light.gd` (novo) | carrega o bake, cria o `LightmapGI` e reaponta cada fatia para a malha que está naquele ponto |
| `chapter_world.gd` | `box()` passa a criar as malhas com `add_uv2`; sem UV2 o lightmap não tem onde pousar |
| `game_settings.gd`, `chapter_ui.gd` | opção "Usar luz e sombra assadas", desligada por padrão, com o estado ao lado |

Resultado medido: **1781 de 3559 malhas recebem o lightmap**. As outras são
modelos importados, que não têm UV2 — continuam iluminadas pela luz real. A
aplicação foi vista em imagem (`.local/assada-2-com.png`): o corredor da
recepção ganha luz de parede e piso que a versão dinâmica não dá.

Três armadilhas do motor encontradas pelo caminho, todas por bissecção:

1. **`duplicate()` de um `LightmapGIData` derruba o Godot 4.0** na hora, sem
   mensagem nenhuma. O código monta um recurso novo e reaproveita só a textura
   do atlas.
2. **Posição não é chave única**: 380 das 3559 malhas dividem o ponto com
   outra. O índice guarda uma fila por posição e a varredura consome em ordem.
3. **O exportador acendia a luz vermelha de emergência**, que nunca acende em
   jogo — o editor mostrou o prédio inteiro vermelho antes de assar. Agora ele
   respeita o estado autorado de cada luminária: 34 luzes viraram 30.

Travas de segurança: se a contagem do bake não bater com a do cenário, recusa
e manda reexportar (fatia errada em cada malha seria pior que nada); e se
menos de 40% casarem, idem.

**Validado:** a aplicação em jogo, a contagem e a imagem; `check` limpo; as dez
suítes passam. **Não validado:** o ganho de FPS. A luz assada hoje **soma** à
dinâmica em vez de substituí-la — para virar desempenho, seria preciso apagar
as lâmpadas reais das áreas cobertas, e isso é outra conversa.

### Apagar as lâmpadas cobertas: o ganho existe, o bake não aguenta

Pedido: fazer a luz assada apagar as lâmpadas reais, para virar desempenho.
Implementado e medido, com a sombra do cenário ligada:

| recepção | lâmpadas acesas | fps |
|---|---|---|
| luz assada desligada | 4 | 116,2 |
| luz assada ligada, lâmpadas apagadas | 0 | **201,5** |

**+73%. E a sala fica preta** (`.local/ganho-recepcao-com.png`). O teste
seguinte explica por quê: mantendo as lâmpadas acesas nos dois casos, ligar a
luz assada muda 118 para 121 fps e **quase não muda a imagem**. Ou seja, este
bake carrega quase nenhuma energia — não tem como substituir a luz real.

Causas prováveis, nenhuma verificada: qualidade baixa com um salto só, lâmpadas
de energia 0,3 a 0,9, e o `uv2_triplanar` dos materiais do projeto, que pode
atrapalhar a leitura do mapa.

Por isso o desligamento ficou atrás de `APAGAR_COBERTAS := false`, com o porquê
escrito no código. Trocar para `true` liga o ganho — e a sala preta junto.

Também entrou, e esse fica valendo: enquanto a luz assada está ligada, o nó
`LightmapGI` segue a energia do prédio, senão o blecaute deixaria de escurecer
o que foi assado. E o corredor fica fora do desligamento de propósito: o pisca
do reator é personagem da casa e some junto com a lâmpada.

**Validado:** as duas medições e as capturas. **Não validado:** se um bake em
qualidade alta resolveria — são ~10 min de forno por tentativa e não testei.

## 2026-11-10 — Claude — Poste de rua parou de iluminar o prédio por dentro

Relato: as luzes de fora estavam corretas no `main` mas "globais" dentro do
prédio. Verdade: parede não barra luz com a sombra do cenário desligada, e o
alcance dos postes (17 m) atravessa a fachada inteira.

Resolvido por máscara de iluminação, não por sombra:
- a geometria de fora ganha a camada `EXTERIOR_LAYER` (32) **somada** à que já
  tinha, então nenhuma câmera muda de comportamento. São 1406 malhas;
- toda lâmpada cujo ponto é `is_outdoors()` passa a iluminar só essa camada.
  São 5: os quatro postes do estacionamento e a da marquise;
- a oclusão guarda a máscara autorada em `base_cull` e devolve **essa**, não a
  cheia, ao reacender a lâmpada. Sem isso ela desfazia a restrição no primeiro
  ciclo.

Conferido em imagem (`.local/vaza-interior.png`): a recepção fica iluminada só
pela luminária dela, e o poste aparece pela janela como objeto de fora, que é
o comportamento certo.

**Sobre assar:** o exportador já faz o que foi pedido — `acender_tudo()`
desliga a oclusão de luz e liga a sombra do cenário antes de coletar
(`scene_export.gd:105-106`). A oclusão por occluder é ajuste de viewport e não
participa do bake.

**Validado:** as contagens, a imagem, `check` limpo e as dez suítes.
**Não validado:** se alguma peça de fora ficou sem a camada e por isso escura —
a marcação cobre o que está sob `architecture`, e cenografia externa criada
noutro nó ficaria de fora.

### Correção da correção: a camada externa ia pelo pai, não pela posição

Relato: depois da restrição das luzes de fora, o poste "só brilhava mas não
iluminava em cone". Verdade, e o furo era o que eu mesmo tinha apontado como
limite na entrega anterior: `tag_exterior_layer()` marcava só o que estava sob
o nó `architecture`. Asfalto, calçada, banco, placa e vaso nascem **direto no
mundo**, não ali dentro — ficaram sem a camada, e as lâmpadas restritas a ela
pararam de iluminar o chão.

Agora a marcação é por **posição** (`is_outdoors`), com o subárvore de
`architecture` somada por garantia.

| | antes | depois |
|---|---|---|
| malhas marcadas como externas | 1406 | **1503** |
| malhas de fora **sem** marca | — | **0** |

Conferido em imagem (`.local/chao-rua.png`): calçada, bancos, fachada e plantas
voltaram a receber luz; antes só os globos das luminárias acendiam.

**Lição, porque o erro foi de método:** na entrega anterior eu verifiquei a
vista de dentro — que era o alvo da correção — e não a de fora, que era a área
que a mudança podia quebrar. Mexer em camada de luz exige olhar os dois lados.

**Validado:** contagens e imagem acima; `check` limpo; as dez suítes passam.
