# NIGHTSHIFT

Capítulo jogável de terror psicológico 3D em primeira pessoa para Windows, feito em Godot 4.0 com GDScript. Sem plugins externos ou APIs durante o jogo.

## Abrir e jogar

- Clique em `Abrir Editor.cmd` para abrir o projeto diretamente no Godot.
- No editor, pressione F6 para executar a cena aberta ou F5 para o projeto.
- Clique em `Jogar.cmd` para atualizar a branch atual, preparar o cache e abrir o menu principal do jogo. Se houver divergência entre commits locais e remotos ou falha de conexão, o inicializador avisa e usa a versão local; a integração deve ser resolvida antes da publicação.
- WASD move, mouse olha, E interage com portas e computador. F liga/desliga a lanterna. Esc pausa e libera o mouse.
- Esc > Configurações > **Vídeo** escolhe a qualidade (Automático, Baixo, Médio, Padrão recomendado ou Alto), a escala de resolução (em % e pixels), o High Texture, que soma com qualquer uma delas (o Alto usa luz em tempo real, "Traçado de raios"; do Padrão para baixo, luz assada), e o modo de tela (tela cheia, janela sem borda ou janela com borda). **Avançado** abre cada ajuste, inclusive a suavização de bordas (FXAA).
- Esc > Configurações > **Idioma / Language** troca o idioma da interface, das placas, dos documentos e das legendas (português, inglês, chinês simplificado, russo, espanhol, japonês, coreano e alemão). Detalhes em [docs/TRADUCAO.md](docs/TRADUCAO.md).
- Esc > Configurações > **Controles** ajusta sensibilidade do mouse, eixo vertical invertido e pausa automática ao trocar de janela (Alt+Tab). As preferências ficam em `user://settings.cfg`; o volume continua em `user://audio.cfg`.
- F1 (demo da HUD), F3/F5 (vulto na frente da câmera) e F4 (portas destrancadas, inclusive a do subsolo, e voo livre) são ferramentas de desenvolvimento: funcionam pelo editor e pelo launcher (build de debug) e ficam desativadas em exports de release.

### Editar o cenário visualmente

Abra **`game/scenes/cenario_editavel.tscn`** (`res://scenes/cenario_editavel.tscn`) no Godot. A cena já contém o prédio e o exterior e também aparece como instância dentro de `main.tscn`. Edite a cena original para salvar as mudanças.

- Expanda `Predio`: há grupos do térreo, `Exterior`, `Escadas`, `SegundoAndar` e objetos do andar superior. Selecione o objeto na árvore e pressione **F** para enquadrá-lo. **W/E/R** alternam mover/girar/escalar no editor 3D. Para duplicar um objeto de cenário existente, use **Ctrl+D**.
- Arraste um `.glb`, `.gltf` ou `.tscn` do painel **Arquivos** para o grupo do ambiente. Posicione-o, ajuste o tamanho e salve com **Ctrl+S**. Depois use **F5** para testar o jogo completo.
- As colisões do mobiliário e dos blocos foram agrupadas aos seus elementos visuais. Mova/rotacione/escale o nó do conjunto. Ao alterar diretamente o tamanho de uma malha ou substituir um modelo, confira também sua `CollisionShape3D`. Em assets novos, selecione a malha e use o menu **Malha → Criar corpo estático de malha triangular** para adicionar colisão onde necessário.
- `PreviewEdicao` fornece luz de trabalho para enxergar o mapa no editor e é descartado no jogo. Para variar o material de um único objeto, torne o recurso **Único** antes de modificá-lo.
- É possível adicionar, mover e remover cenário e ajustar materiais/luzes. As piscadas e o apagão continuam sob controle do jogo; a intensidade configurada é a intensidade nominal da luz.
- Os itens em `ReferenciasDoRoteiro_NaoEditar` continuam ligados ao roteiro, mas seu posicionamento agora é salvo e aplicado no jogo. Para mover telefone, documentos e gravador, selecione o nó raiz `ReferenciaInteracao` do objeto e mova o conjunto: malha e colisão devem acompanhar a edição. Edições já feitas nos filhos também são respeitadas. Mantenha scripts, colisões e metadados `vesper_*`. Portas, câmeras, relógios e `ReferenciaTerminal` têm lógica própria; preserve a hierarquia interna. Para decoração independente, adicione um asset novo em vez de duplicar uma referência de gameplay.

As edições salvas são aplicadas ao iniciar o jogo, sem manter uma segunda cópia das colisões. A geração por código continua como base da lógica. Para alterações visuais futuras, edite esta cena em vez dos geradores de geometria dos scripts. Não execute `tools/bake_scenery.gd` para atualizar alterações manuais: ele é uma ferramenta de migração e recusa sobrescrever uma cena existente sem a opção explícita de substituição. As pequenas cenas em `scenes/scenery_models/` apenas selecionam variantes de assets originais.

### Salas de apoio e bolsa de serviço

O térreo agora tem almoxarifado (entre segurança e técnica) e copa (em frente à segurança). A sala de pessoal ocupa a área após reuniões no segundo andar. As novas salas usam os modelos já licenciados no projeto e aparecem na planta do tablet. O segundo andar tem ainda a gerência, ao lado da TI, só com móveis. Os sanitários dos dois andares ficam trancados com aviso, porque o projeto não tem modelos de louça; a porta do pátio, na torre de serviço, também não abre.

Durante o reparo de F1, o cartucho correto está em um armário trancado da TI. O aviso indica a sala de pessoal; o livro de entrega na copa explica onde ficou sua chave. Busque-a na bancada do almoxarifado, abra pessoal e recolha a chave TI. Abra o armário, pegue o cartucho de 20 A e siga a ordem de manutenção. Os itens podem ser encontrados antes da falha, sem exigir uma ordem artificial de leitura dos documentos.

**I** abre/fecha a bolsa de serviço: selecione um item para consultar identificação e uso; **J** reúne documentos. Chaves são utilizadas automaticamente na fechadura correspondente e peças no suporte F1. Objetos essenciais não podem ser descartados. O checkpoint armazena itens, documentos, portas destrancadas e o armário aberto; saves que já retiraram ou instalaram a reposição continuam válidos. A HUD de exploração não mantém a lista de equipamentos na tela e as dicas de teclas desaparecem após a introdução.

Para editar os acréscimos, abra `res://scenes/novas_salas.tscn`; ela está instanciada em `cenario_editavel.tscn`. Mantenha os metadados `exploration_*`, os nomes `Leaf` e os scripts das portas/luminárias. A ferramenta `tools/add_exploration_rooms.gd` foi uma migração única e recusa reaplicar sobre salas existentes. Não a execute para atualizar o mapa. O cenário anterior à integração foi copiado para `.local/before-exploration/` como backup local, fora do Git.

### Editar a mão e a lanterna visualmente

Abra `game/scenes/mao_lanterna.tscn` (no Godot: `res://scenes/mao_lanterna.tscn`). A cena contém o braço, a manga, a lanterna, o esqueleto e a pose `Pegada`. F6 mostra o enquadramento em primeira pessoa com câmera e iluminação de prévia. O jogador instancia essa mesma cena ao equipar a lanterna.

- Selecione `MaoLanterna` e altere seu Transform para mudar a posição do conjunto na tela. `ArmRig` controla o alinhamento do braço; `Lanterna` pode ser movida/girada independentemente para encaixar na abertura da pegada.
- Para os dedos, selecione `PoseAnimation`, escolha a animação **Pegada** e coloque o cursor no tempo **0**. Selecione `ArmRig/arms/Skeleton3D`, escolha o osso do dedo e ajuste a rotação no editor 3D/Inspetor. Insira ou atualize a chave de rotação desse osso no tempo 0 e salve a cena. As trilhas `finger_thumb1.r`, `finger_thumb2.r` e `finger_thumb3.r` controlam o polegar.
- A pose estática também aparece ao abrir a cena. Para mudar o resultado no jogo, atualize as chaves de **Pegada**: uma alteração temporária no osso sem atualizar a animação será substituída pela pose salva ao executar.
- A cena contém somente o braço direito (`.r`). Para girar dedos, use a ferramenta de rotação do editor; não desloque a malha `arms_mesh` em relação ao esqueleto nem altere manualmente os quatro componentes do quaternion. Isso pode deformar a pele e produzir chaves inválidas. O enquadramento do conjunto deve ser ajustado no nó `MaoLanterna`.
- Os movimentos (subir ao pegar, apertar o botão, ir à frente ao usar algo) ficam em `scripts/hand.gd` e somam por cima da pose salva; a duração de cada um está em `DURACAO`.
- `Preview` serve apenas à edição/F6: sua câmera, ambiente e luz são removidos ao equipar no jogo. Mantenha as malhas na camada visual 2 para não aparecerem no CCTV nem gerarem sombras no cenário. A origem do feixe é recalculada pela lente da lanterna ao iniciar.

As malhas nativas em `game/assets/models/viewmodel/` derivam dos modelos CC0 já incluídos (WRAD Arms e Innerscene), com os materiais locais e a manga do projeto. Não é necessário atualizar o Godot 4.0 nem instalar um plugin para editar essa cena.

### Expansão — segundo andar e Registros Incompletos

O reparo da energia agora exige exploração: a ordem de manutenção está na administração do segundo andar e o fusível compatível na sala de TI. Retire o cartucho queimado com os circuitos isolados, instale a reposição e siga a sequência encontrada na nota. O aviso junto ao painel não contém a solução.

Após concluir a primeira hora, escolha **Continuar — Registros Incompletos**. O capítulo 2 inclui nove cenas, CAM-04/CAM-05, diagnóstico de rede, gravações com pausa/avanço/zoom, decisão sobre a porta prevista, investigação de Henrique e uma saída alternativa pela administração/escada de serviço. As escadas são contínuas e transitáveis; o diário e os saves acompanham ambos os capítulos. Use Tab ou M no segundo andar para consultar a nova planta.

Percurso, critérios, compatibilidade de saves e limites: [docs/CHAPTER_2.md](docs/CHAPTER_2.md). Para experimentar o reparo novo desde o início, use Nova partida; checkpoints antigos que já restauraram a energia continuam após essa tarefa.

### Capítulos 3, 4 e 5 — O Funcionário Ausente, O Protocolo e Última Transmissão

A tela de conclusão do capítulo 2 agora oferece **Continuar — O Funcionário Ausente**. Os checkpoints parados no fim do capítulo 2 abrem nessa tela. A noite segue até as 05h00, em três capítulos e três finais.

- **Capítulo 3 (02h00–03h00):** o perfil de Henrique leva a um pavimento que não consta na planta. A partir desse capítulo, uma porta nova no patamar do 2º andar da escada de serviço dá acesso ao setor, que fica em cima do 2º andar. O capítulo inclui prontuários no RH, gravações de 2006 para pôr em ordem, a sala de observação com vidro, o teste 14, o ramal 000 e um corredor que se repete.
- **Capítulo 4 (03h00–04h00):** o terminal fala como `VESPER//` (âmbar) e pode mentir; o tablet continua com as anotações de Daniel. Há três decisões possíveis na porta de emergência, a CAM-00, que imita o jogador, uma recepção reproduzida, a gravação real de Augusto, uma validação sem fim e o modo de contenção.
- **Capítulo 5 (04h00–05h00):** o subsolo do Projeto MÍMESIS, aberto pela porta trancada desde o capítulo 1. Inclui laboratório, perfis preservados, três transmissões, o arquivo do Daniel original, a sala de manutenção (opcional) e o núcleo. Os finais **A** e **B** estão sempre disponíveis; o **C** exige as evidências e a exportação preparada. A decisão grava um checkpoint antes da confirmação.

No terminal, as teclas 6, 7 e 8 mostram as câmeras CAM-06, CAM-07 e CAM-08, e a tecla 0 mostra a CAM-00, quando existirem. O mapa do tablet é uma foto de cima de cada andar, com portas, câmeras e jogador ao vivo; os botões de andar aparecem conforme a história libera (2º andar, "3º — SEM REGISTRO" e "Subsolo"). As fotos ficam em `game/assets/ui/` e são geradas no projeto 4.0 (`tools/godot.ps1 -Mode planta`): refaça lá e copie depois de mover parede ou móvel. Os setores novos são construídos por código (`research_floor.gd`, `basement.gd`) em áreas fechadas fora do terreno e se ligam ao prédio por portas de transição. A fachada e as plantas dos dois pisos não mudam. O percurso, as decisões de design, a cobertura de testes e os limites estão em [docs/CHAPTERS_3_5.md](docs/CHAPTERS_3_5.md); o roteiro fica em [docs/narrative/](docs/narrative/).

### Prédio empilhado e exterior

O segundo andar ocupa a projeção do térreo, a 4,2 m de altura. A escada principal e a de serviço têm dois lances com retorno de 180°, patamar, corrimãos, fechamento lateral e colisão contínua. A rota de manutenção e os eventos dos dois capítulos acompanham essa implantação; CAM-04/CAM-05 e seus arquivos usam as posições das lentes no novo piso.

A chegada começa no estacionamento externo. Há marquise aberta, fachada dos dois pavimentos, porta de vidro, janelas com vãos reais e colisão, peitoris, caixilhos, cobertura, calhas, equipamentos no telhado, carros, bancos, canteiros, árvores, grades, postes, drenagem e chuva. As janelas mostram o cenário do próprio jogo. O exterior usa geometria e materiais locais; não exige downloads.

Checkpoints anteriores recebem migração de posição para o novo piso ou um patamar seguro da escada, mantendo objetivos e inventário. Para ver a nova chegada, use **Nova partida**. A planta de emergência também foi atualizada. Detalhes técnicos e cobertura: [docs/BUILDING_LAYOUT.md](docs/BUILDING_LAYOUT.md).

### Arte e apagão do edifício

O arquivo tem estantes metálicas com travessas, ferrugem, livros individuais de volumes/cores variados e etiquetas. O terminal mantém os feeds e ganhou gabinete CRT profundo, grelhas, parafusos, suporte dos três monitores, cabos, torre e nobreak. A vegetação usa folhas curvas, caules e partes secas; os sedãs têm vidros inclinados, pilares, portas, retrovisores, rodas, frisos e ferrugem. Tábuas em alguns vãos, trepadeiras, folhas caídas e fissuras no asfalto reforçam o abandono externo.

Pisos e paredes variam por ambiente: lajota clara na recepção/corredores, vinílico gasto na segurança/TI, piso terroso no arquivo, concreto na técnica/escadas e tábuas na administração/reuniões. Os materiais agora combinam seis conjuntos fotográficos CC0 do Poly Haven — reboco rachado, alvenaria exposta, fachada com musgo, concreto gasto, asfalto com detritos e terra com folhas — com poeira acumulada nos cantos, manchas e escorridos de umidade. As imagens estão em `game/assets/textures/decay/`, com fontes e licenças registradas; não há downloads durante o jogo.

**High Texture** (Configurações → Vídeo; o Alto já vem com ele, e o Automático só liga em computador forte; no código, `ultra_graphics.gd`): piso encerado e asfalto molhado com reflexo, sombra nos cantos, luz da rua entrando pelas janelas, chuva mais visível, poeira, marcas de água e uma cor por andar. Pesa mais na placa de vídeo. Liga e desliga durante o jogo; desligado, o visual é o de sempre.

Na falha do disjuntor do capítulo 1 e no apagão do capítulo 2, as luminárias dos dois pisos, escadas e terreno, incluindo as lâmpadas emissivas, se apagam. A lanterna continua a bateria. O terminal preserva CCTV/documentos pelo nobreak, mas seu halo de luz também apaga. A iluminação natural e o fenômeno Mêmesis seguem independentes da rede elétrica. O reparo completo do fusível/disjuntores restaura a alimentação; checkpoints preservam a condição de apagão.

A revisão das superfícies unifica as faces externas e substitui a camada de fachada excessivamente escura por reboco pintado com fissuras finas e umidade. Poeira interna e asfalto recebem tratamentos separados; poças são áreas molhadas irregulares no próprio material do chão. Portas e janelas têm pintura fosca e depósitos de sujeira, e o teto usa reboco pintado. Placas de direção ficam nas paredes e as carcaças das luminárias não projetam sombras sobre sua própria luz.

A fachada ganhou pilares e embasamentos de concreto, vergas e molduras nas janelas, cornijas com pingadeiras metálicas e uma marquise mais espessa com apoios largos. Reboco claro no térreo, pintura esverdeada desbotada no pavimento superior, concreto gasto e alvenaria na base da torre de serviço criam variação de materiais. O letreiro central, juntas e grelhas completam o exterior. A planta interna e os vãos permanecem os mesmos.

### Capítulo 1 — O Primeiro Turno

A partida começa diante da entrada do Vesper. Abra a porta, leia o envelope no balcão, entre na segurança e consulte as dicas no tablet (Tab/M). Pegue a lanterna na mesa para ver a mão e o item em primeira pessoa. A sequência contém oito cenas, três puzzles, anomalias, documentos e conclusão. Esc permite salvar/carregar checkpoint e ajustar o áudio. J abre o diário com documentos e mensagens coletados.

O primeiro ato agora inclui eventos de olhar e de retorno da ronda, entrada e escadaria, terminal inicialmente desligado, identificação dos elementos nas imagens, sons posicionais, interferências, impressora e escolha de investigar ou ignorar o telefone no encerramento. Veja a matriz de implementação e as limitações em [docs/ACT_1_ACCEPTANCE.md](docs/ACT_1_ACCEPTANCE.md).

O cenário utiliza texturas PBR 1K do ambientCG, modelos glTF texturizados do Poly Haven e modelos GLB do Kenney Furniture Kit. Cadeira, mesas, rádio, cadernos, luminária de mesa e armário utilizam os modelos do Poly Haven. O braço em primeira pessoa utiliza o modelo rigado e texturizado WRAD Arms (CC0), com pose de pegada; a lanterna é um modelo cilíndrico da Innerscene (CC0). Monitor, telefone e silhuetas possuem geometria mais arredondada. A iluminação é mais escura, com sombras e pontos de luz localizados. Chuva, zumbido, passos, telefone, arrasto, batidas, rádio e impressora possuem efeitos sonoros; as falas permanecem legendadas, aguardando dublagem. O roteiro de 30–35 minutos ainda não representa a duração medida desta versão.

Os objetos da mesa foram separados para evitar sobreposição entre teclado, mouse, rádio, lanterna e relatório. Papéis e livros apoiam-se no tampo; livros decorativos usam as alturas reais das prateleiras; o diagrama elétrico é montado verticalmente. O feixe da lanterna parte da lente e aponta para a mira, com balanço reduzido ao caminhar.

### Sons do Vesper

Os efeitos físicos agora usam gravações CC0 incluídas no projeto: passos com variações em piso rígido/madeira, telefone fixo, mecanismo de impressão antigo, interruptor, portas, rangido/arrasto e chegada do carro. A chuva fica abafada no interior, com transição suave; a ventilação desaparece no apagão. Portas têm sons ao abrir/fechar, os eventos mantêm posição 3D e os efeitos recebem reverberação interna discreta. A interferência do rádio e o leito de infrassom anterior continuam presentes. Vozes ainda aguardam dublagem.

Fontes, autores, adaptações e limites: [game/assets/audio/vesper/SOURCES.md](game/assets/audio/vesper/SOURCES.md). Tudo funciona offline; Python e ffmpeg servem somente para reproduzir a preparação dos assets. A mixagem final em fones/caixas ainda requer playtest.

### HUD

O jogo abre num **menu principal** sobre o estacionamento do Vesper na chuva: Novo turno, Continuar (último checkpoint), Capítulos (1 a 5), Configurações e Sair. O `Jogar.cmd` abre direto nesse menu; para pular para um capítulo pela linha de comando, use `tools\godot.ps1 -Mode run -Capitulo N`.

A HUD usa a fonte condensada do Windows (Bahnschrift) e um acento âmbar. No canto direito ficam cômodo, horário e estado real da lanterna. Ao mudar de cena ou de objetivo, um aviso aparece no canto esquerdo e some; a dica completa continua no tablet (Tab/M). Sob a mira aparece a tecla E desenhada com a ação. As legendas ficam embaixo, em faixa de cinema, com o nome de quem fala em âmbar. Documentos abrem como folhas de papel datilografadas (E guarda, Esc fecha). A pausa é um menu lateral com diário, configurações e volta ao menu principal. Não há indicadores fictícios de vida ou bateria.

Para revisar a interface sem jogar: `Godot_v4.0-stable_win64_console.exe --disable-render-loop --path game -- --smoke-test --ui-capture` grava `.local/ui-*.png` (menu, HUD, documento, diário, bolsa, pausa, configurações, vídeo, tablet, terminal). Com `--idioma=de,ru` grava também nesses idiomas.

Veja `docs/CHAPTER_1.md` para o percurso completo de validação, arquitetura, checkpoints e limitações.

### Planta e relógios

Há plantas do térreo emolduradas nas paredes da recepção e da segurança. Mire na planta e pressione E para ampliá-la; E ou Esc fecha a consulta. Cada exemplar marca seu próprio ponto de instalação com “Você está aqui”. Os relógios da recepção, segurança e corredor têm ponteiros e leitura digital, sincronizados com os horários narrativos 23:57, 00:00 e 01:00. O relógio da recepção continua visível pela CAM-01 para a inspeção inicial.

### Computador e câmeras

Aproxime-se do monitor na sala de segurança e pressione E. Troque canais com 1–5, setas ou pelos botões. As três câmeras do térreo estão disponíveis inicialmente; CAM-04/CAM-05 são liberadas pelo reparo de rede no capítulo 2. Z alterna o zoom, inclusive nos arquivos. A interface oferece inspeção, reporte e, na segunda hora, reprodução, pausa, navegação temporal e investigação. E, Esc ou Sair devolvem o controle do personagem. O primeiro Esc sai do computador; fora dele, Esc abre a pausa.

O monitor físico e a interface usam o mesmo SubViewport de 640×360: somente a câmera selecionada é renderizada. O mundo continua ativo durante o monitoramento, mas movimento e lanterna ficam bloqueados até sair do terminal. As texturas de piso, parede e madeira estão incluídas em `game/assets/textures/`; modelos em `game/assets/models/`. Todos funcionam offline, sem plugins. Créditos e licenças estão em `game/assets/ART_CREDITS.md`.

Após atualizar os arquivos, aguarde a importação de texturas/modelos no editor antes de pressionar F5. Materiais usam cor, normal OpenGL e rugosidade com mapeamento em escala de mundo. O renderizador é Forward+ (Vulkan), exigido pelo FogVolume do Mêmesis.

Arquivos `.import` guardam as configurações compartilhadas; o cache dentro de `game/.godot/` é gerado em cada computador e não é versionado. Atualizações das configurações de compressão também exigem reimportar texturas já existentes. O atalho prepara esse cache automaticamente. Como alternativa, abra `Abrir Editor.cmd` e aguarde a importação terminar antes de pressionar F5.

O atalho `Jogar.cmd` executa `git pull --ff-only` na branch atual e depois abre o importador do Godot em segundo plano. O jogo só inicia quando a varredura termina e os arquivos importados são validados. O cache é incremental: não é apagado a cada início. Os modos `check` e `test` também preparam as importações, sem atualizar o Git.

Se houver alterações locais, o atalho preserva o trabalho, avisa que pulou a atualização do Git e joga a versão local. Ele não troca de branch, não faz stash/reset e não cria commits. Sem upstream ou sem Git, também utiliza a versão local com aviso. Falha de rede, autenticação ou histórico divergente interrompe a atualização; use `-Offline` para optar explicitamente pela versão local. Para preparar sem abrir o jogo, use `-Mode prepare`.

```powershell
# Jogar a versão local, atualizando apenas o cache:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode run -Offline
```

Falhas na preparação permanecem visíveis na janela do atalho. Os logs estão em `.local/launch-import.log` e `.local/launch-import-errors.log`. O helper em `game/addons/launch_import/` só executa a preparação quando iniciado pelo launcher; no editor normal fica inativo. Ele usa o [EditorFileSystem do Godot 4.0](https://docs.godotengine.org/en/4.0/classes/class_editorfilesystem.html).

### Abrir pelo PowerShell

Os arquivos `.cmd` devem ser executados com duplo clique no Explorador de Arquivos; não cole seu conteúdo no PowerShell. Para abrir o editor pelo PowerShell, na pasta do repositório, execute:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode editor
```

Para jogar diretamente, use o mesmo comando trocando `-Mode editor` por `-Mode run`.

Cada desenvolvedor configura seu próprio executável, sem alterar o script compartilhado. O atalho procura, nesta ordem: variável `NIGHTSHIFT_GODOT`, arquivo local `.local/godot-path.txt`, comando `godot` no PATH e a instalação portátil Godot 4.0 na pasta Downloads do usuário. Veja o passo a passo em `CONTRIBUTING.md`.

O renderizador era Compatibility, escolhido para reduzir exigências de GPU, e migrou para Forward+ porque o corpo do Mêmesis é um FogVolume, que só existe nesse backend. A troca passa a exigir GPU com Vulkan. O preset mobile segue em `gl_compatibility`, onde o vulto não aparece. Godot 4.0 é a versão local confirmada; uma atualização da engine deve ser validada em uma tarefa separada.

Os atalhos mantêm configurações e dados do editor na pasta local `.local/`, ignorada pelo Git. As variáveis APPDATA/LOCALAPPDATA são ajustadas somente no processo iniciado pelo atalho. A importação direta de `.blend` está desativada; modelos podem ser importados como `.glb` sem instalar Blender.

## Validação

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode check
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode test
```

O modo check analisa todos os scripts. O modo test abre uma janela temporária e verifica a progressão das oito cenas, os três puzzles, alcance de itens por raycast, renderização CCTV, checkpoints e conclusão. Ele usa posições controladas, sem simular uma partida inteira caminhando. Pré-visualizações são salvas em `.local/`. O percurso manual completo está em `docs/CHAPTER_1.md`.

## Asset zoo

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode zoo
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\godot.ps1 -Mode zoo-report
```

O modo zoo abre `scenes/zoo.tscn`: todos os 47 modelos de `assets/models` em grade, em escala real, com o mesmo ambiente do prédio e uma luz de apoio. Cada etiqueta mostra peso em fonte, peso no `.pck`, VRAM estimada de textura, triângulos, superfícies e texturas; o canto superior traz os totais. Câmera livre com WASD/Q/E e botão direito do mouse, `L` alterna as etiquetas, `Esc` sai. Serve para conferir arte e custo de uma vez após mexer em import, material ou iluminação. Mãos em primeira pessoa e o corpo do Mêmesis ficam de fora.

O modo zoo-report faz a mesma medição sem janela e escreve `docs/asset-weights.md`, ordenado pelo peso no `.pck`. A VRAM é estimativa RGBA8 com mipmap, teto e não número exato: a compressão do `.ctex` reduz o valor real.

## Exportação

Para gerar um executável, instale os export templates da mesma versão 4.0.stable pelo menu Editor > Manage Export Templates. Depois use Project > Export > Add > Windows Desktop. O editor não exige esses templates para rodar o projeto. Não há integração Steam nesta etapa.

## Escopo atual

Capítulos 1 e 2 conectados pelo segundo andar: reparo com nota/fusível, três puzzles de investigação do segundo capítulo, cinco câmeras, arquivos reconstruídos e decisões persistentes. Dublagem, animações humanas detalhadas, mixagem e testes de ritmo com jogadores ainda estão pendentes; o capítulo 3 não está implementado.

## Trabalho em equipe

Repositório: https://github.com/LucasMoreira-Niwnk/NightShift

Consulte [CONTRIBUTING.md](CONTRIBUTING.md) para configurar outra máquina, criar branches, validar e enviar commits por pull request.


### Escada de serviço e objetos importados

A escada de serviço usa dois lances no eixo das portas, unidos por uma galeria lateral no meio do percurso. A chegada superior se alinha à administração e a inferior à segurança. Corrimãos, rodapés de proteção e envelopes de colisão fecham as bordas expostas; piso, degraus e paredes usam concreto fotográfico. Checkpoints antigos nessa escada são realocados para patamares seguros (map revision 3).

Luminárias fluorescentes e arandelas industriais usam modelos CC0 do Poly Haven. O difusor acompanha visibilidade e energia da luz, inclusive nas piscadas e no apagão geral. Computador e impressora ficam próximos da parede da segurança; monitor, gabinete, impressora, telefone, portas opacas, câmeras, quadro, estantes, plantas, carro e decoração utilizam modelos externos. Há extintor, vassoura, caixas e materiais de escritório em pontos fora das rotas. Estrutura, corrimãos, colisões, documentos de roteiro e detalhes interativos permanecem editáveis no Godot. Fontes/licenças em `game/assets/ART_CREDITS.md`; nenhum download ocorre durante o jogo.

### Posicionamento e mobiliário

As posições das interações e de suas malhas/colisões acompanham o cenário editável. O balcão da recepção conserva a posição visual editada, com suas colisões alinhadas. Bancos e enciclopédias usam modelos PBR CC0 do Poly Haven, documentados em `game/assets/ART_CREDITS.md`. Os volumes ficam apoiados nas superfícies reais das prateleiras.

Nas salas de apoio, o lado de trabalho das mesas fica voltado às cadeiras; caderno, chaves e documentos ficam apoiados no tampo. O armário da TI fica encostado na parede lateral e sua etiqueta/anotação acompanham o móvel. `ArmarioTI/it_cabinet/FuseSocket`, na cena `novas_salas.tscn`, define o encaixe da reposição: ao editar o armário ou esse marcador, o fusível acompanha a posição ao iniciar o jogo.

### Ambientação editável

Objetos de ambientação ficam em **`game/scenes/ambientacao.tscn`** (`res://scenes/ambientacao.tscn`), instanciada em `cenario_editavel.tscn` ao lado de `novas_salas.tscn`. Os grupos `AmbientacaoTerreo` e `Ambientacao2Andar` estão divididos por cômodo (copa, almoxarifado, segurança, recepção, corredor, sala técnica, arquivo, sala de pessoal).

- Cada objeto é um nó com o script `scripts/prop_slot.gd`. O nó marca a **base** do objeto: mova/gire o nó e ajuste o tamanho em `dimensions` (metros, antes da rotação). `asset` aponta para o `.gltf/.glb`, e o modelo aparece no editor e no jogo, centralizado e apoiado no chão do nó. `solid` cria uma colisão em caixa com o mesmo tamanho; desligue-a para papéis e objetos sobre mesas. `visible_parts` escolhe variantes de modelos com várias malhas (ex.: `binder_notebook_closed`).
- Para acrescentar um objeto, duplique um nó existente (**Ctrl+D**) e troque `asset`/`dimensions`. Use proporções próximas às do modelo original para não esticá-lo. Os quadros de avisos e o calendário são malhas simples com `Label3D` e podem ter o texto editado no Inspetor.
- O grupo `Ambientacao2Andar` recebe a camada de culling do segundo andar em `exploration.gd`; um grupo novo no segundo andar precisa ser incluído ali.
- Os modelos Kenney simplificados da segurança, recepção e sala técnica (cadeira, cabideiro, lixeira e caixas) estão ocultos em `cenario_editavel.tscn` (`visible = false`) e foram substituídos por modelos fotográficos do Poly Haven já incluídos no projeto. As colisões invisíveis originais desses pontos continuam no lugar.

### Acabamento da escadaria principal

A escadaria principal possui piso contínuo de concreto texturizado sob os lances e o mesmo acabamento nos três patamares. O patamar superior tem mureta com capeamento, corrimão metálico e colisão nas bordas abertas; o vão do lance permanece livre. O conjunto novo é editável em `cenario_editavel.tscn`, no grupo `Predio/Escadas_2075/AcabamentoEscadariaPrincipal`. Os ajustes de portas, materiais e ambientação documentados pelo Claude permanecem na cena.
