# Capítulos 3, 4 e 5 — implementação

Roteiro, falas e regras: [narrative/CHAPTER_03.md](narrative/CHAPTER_03.md), [CHAPTER_04.md](narrative/CHAPTER_04.md), [CHAPTER_05.md](narrative/CHAPTER_05.md), [ENDINGS.md](narrative/ENDINGS.md) e a bíblia [LORE.md](narrative/LORE.md). Este arquivo descreve o que foi construído no jogo, onde está cada peça e o que ainda depende de playtest.

## Como jogar

Ao fim do capítulo 2, a tela de conclusão agora tem **Continuar — O Funcionário Ausente**. Cada capítulo seguinte termina com o seu próprio "Continuar". Checkpoints antigos parados no fim do capítulo 2 abrem nessa mesma tela.

| Capítulo | Horário | Estágios | Onde |
|---|---|---|---|
| 3 — O Funcionário Ausente | 02h00–03h00 | 19–26 (27 concluído) | Segurança → pavimento sem registro → corredor repetido → segurança |
| 4 — O Protocolo | 03h00–04h00 | 28–35 (36 concluído) | Segurança, corredor do térreo, CAM-00, recepção reproduzida, 3º andar, contenção |
| 5 — Última Transmissão | 04h00–05h00 | 37–44 (45 epílogo) | Subsolo do Projeto MÍMESIS |

Teclas novas no terminal de CCTV: **6** CAM-06, **7** CAM-07, **8** CAM-08, **0** CAM-00 (quando existem). As setas percorrem só as câmeras disponíveis.

## Mapa

O 3º andar fica **em cima do 2º**, cego por fora, e se chega a ele a pé pelo lance extra da torre de serviço. Os outros espaços novos não alteram a fachada nem a planta: ficam em **bolsões fechados a 160 m do terreno**, fora do alcance da câmera do jogador (70 m), e se ligam ao prédio por **portas de transição** (escurecimento curto e deslocamento). Isso é coerente com a ficção (o Vesper é uma reconstrução incompleta) e evita mexer no culling por andar, na chuva e nas migrações de checkpoint.

| Espaço | Script | Entrada |
|---|---|---|
| Pavimento sem registro (3º): lance extra, vestíbulo, corredor de pesquisa (CAM-06), RH, Arquivo Histórico, sala de observação (CAM-07) com vidro, sala de equipamentos | `game/scripts/research_floor.gd` | Porta no patamar do 2º andar da escada de serviço, onde antes há só parede (aparece no estágio 20) |
| Corredor repetido (dois módulos idênticos) | `research_floor.gd` (`build_loop`) | Porta do vestíbulo no estágio 25 |
| Recepção reproduzida | `research_floor.gd` (`build_fake_reception`) | Porta "RECEPÇÃO" no fim do corredor de pesquisa, só no estágio 31 |
| Subsolo: escadaria de três lances, corredor de contenção (CAM-08), laboratório, perfis, controle, servidores, manutenção, núcleo | `game/scripts/basement.gd` | Porta "SUBSOLO" na escada de serviço do térreo (face oeste da parede do almoxarifado). Existe desde o capítulo 1, trancada |
| Sala filmada pela CAM-00 / sala de simulação | `basement.gd` (`build_simulation`) | Só pela CAM-00 (cap. 4) e pelo erro do puzzle das três salas (cap. 5) |
| Três salas das transmissões | `basement.gd` (`build_transmissions`) | Só por SubViewport no console de controle |
| Sala branca (Final C) | `basement.gd` (`build_white_room`) | Só pelo Final C |

`sector_kit.gd` reúne as ferramentas de construção (paredes com rodameio, pisos e tetos que não se sobrepõem, vãos de 1,5 m com verga a 2,5 m, luminárias registradas no ritmo do prédio, luzes de emergência, lances com rampa de colisão contínua e persianas). Os setores usam os mesmos materiais e modelos CC0 do prédio. O shader `aged_architecture.gdshader` só aplica a "fachada" dentro do terreno (`|x| < 60 m`), para que as paredes internas dos bolsões não recebam reboco externo.

Luzes que não dependem da rede (emergência vermelha da contenção, sala da CAM-00, salas das transmissões e sala branca) ficam sob `World/LuzesIndependentes` e não entram no apagão. As demais luminárias dos setores seguem o apagão e o ritmo do reator, como o resto do prédio.

## Lógica

| Arquivo | Papel |
|---|---|
| `late_chapters.gd` | Roteador: transições, portas dos setores, diálogos legendados, câmeras disponíveis, evidências (com reconstrução a partir dos eventos) e correspondência comportamental calculada a partir das escolhas salvas (64–79). |
| `chapter_three.gd`, `chapter_four.gd`, `chapter_five.gd` | Cenas, puzzles, sustos e objetivos de cada capítulo. |
| `endings.gd` | EndingManager: A e B sempre; C só com as quatro evidências e a exportação preparada. Checkpoint gravado antes da confirmação. Finais vistos em `user://progress.cfg`. |
| `late_ui.gd` | Telas: DVR de 2006, teste 14, protocolo 020, porta de emergência, validação, quadro de cortiça, três transmissões, teclado, exportação, decisão, epílogos e créditos. |
| `late_data.gd` | Todos os textos (fonte: `docs/narrative`). |

Integrações: `chapter.gd` roteia objetivo, interação, portas, terminal, câmeras, horário, apagão (estágio 34) e checkpoints para os estágios ≥ 19; `chapter_ui.gd` mostra títulos/progresso e as telas de conclusão; `computer.gd` e `security_console.gd` ganham as câmeras novas, ações contextuais e a gravação "infinita"; `recording_player.gd` delega as gravações de 2006; o tablet mostra "3º — SEM REGISTRO" e "Subsolo"; a bolsa mostra as evidências-chave.

### Decisões tomadas onde o roteiro deixava em aberto

- **[DECISÃO C1]** 3º andar como pavimento que não consta na planta (proposta da auditoria). O "lance a mais" fica atrás da porta nova no patamar do 2º andar da escada de serviço e sobe, dentro da torre, até o setor.
- **[DECISÃO C2]** Subsolo pela escada de serviço do térreo, porta trancada desde o capítulo 1.
- **CAM-00** existe só durante a cena 3 do capítulo 4; depois some da lista.
- **Cap. 4, porta de emergência:** "Abrir" leva a "outro corredor principal" que é o mesmo, pelo lado oposto (transição até a ponta da recepção). O visor mostra luz fluorescente; com `resist`, a CAM-02 mostra Daniel do lado de fora (camada só do CCTV).
- **Cap. 4, contenção:** rota corredor de pesquisa → escada de serviço → térreo → segurança (a pé pelo lance extra; o 2º andar fica fora da rota, porque a porta do setor dá na própria escada de serviço). A entidade usa o vulto Mêmesis existente, sete marcadores a ≥ 3 m da rota e só troca de marcador fora da tela ou ocluída; parado 20 s, recua.
- **Cap. 5, sala de servidores:** fica livre a partir do puzzle das três salas, porque o medidor de consumo (um dos três sensores) está nela. O arquivo protegido só abre depois da sala B.
- **Ramal 000 (cap. 3):** o telefone toca quando a fita é recolhida. Ignorar = 25 s sem atender, ou sair do raio de 6 m depois de ter chegado perto, ou deixar o pavimento.
- **Corredor repetido:** a costura fica 1 m depois do meio do módulo, para o jogador nunca reaparecer encostado na porta de trás; névoa no corredor disfarça a diferença de distância do fundo antes e depois da costura.

## Validação automatizada

`late_chapters_tests.gd` roda dentro de `-Mode test`, depois do capítulo 2, e imprime `LATE_CHAPTERS_TEST_OK`. Cobre:

- piso de apoio em 25 pontos dos setores; câmeras dos setores separadas das cinco do prédio; luzes independentes fora do registro do apagão;
- caminhada real (controlador, sem teleporte) no lance extra do 3º andar e nos três lances do subsolo, sem queda livre;
- alcance por raio de pastas, DVR, interruptor, telefone, porta lateral do loop, envelopes, gaveta de Augusto, rack SV-2, quadro do andar, quadro de cortiça, console, arquivo original, painel de exportação, terminal do núcleo e portas de transição;
- capítulo 3 inteiro: tick 68→69, pastas erradas e dica, as cinco ordens erradas e B→C→A, arquivo D, gravação não altera a fechadura real, observador, teste 14 (botões nunca resolvem; interruptor resolve), fita na bolsa, ignorar e atender o ramal 000, costura do loop, salvar/carregar dentro do loop, saída lateral, gravação infinita e conclusão às 03h00;
- capítulo 4: obey/resist/investigate (cada um com efeito e persistência), CAM-00 com os três testes, recepção reproduzida e sessão 019, gravação de Augusto, troca da voz para MÍMESIS, validação infinita com dica na 8ª, contenção (apagão, luzes vermelhas, marcadores a ≥ 3 m da rota), ocupante único mesmo após carregar, autorização às 04h00;
- capítulo 5: descida com ecos, quadro de cortiça (erros e dica), reconhecimento, três transmissões renderizadas, sala de simulação ida e volta, dica dos sensores, arquivo DR-020, teclado 006, mensagens de cada campo errado do painel, Final C condicionado às evidências, conversa final;
- finais: checkpoint antes da confirmação, cancelar, A (recepção ao amanhecer e epílogo), B (novo operador e gravador), C (dissolução e sala branca sem câmeras), carregar a decisão após cada final e registro dos três finais.

## Não validado / limites

- **Visual e ritmo não foram inspecionados por uma pessoa.** As capturas do teste ficam em `.local/chapter3-*.png`, `chapter4-*.png`, `chapter5-*.png`, `ending-*.png`. Iluminação, legibilidade das placas, enquadramento das câmeras novas e o disfarce da costura do loop precisam de playtest.
- Durações de 35–45 min por capítulo não foram medidas.
- Vozes seguem só legendadas (mesma limitação dos capítulos 1–2). O "sussurro" e os ecos usam o efeito de estática posicional existente.
- Sem opção de redução de flashes: as falhas de luz dos sustos são curtas (≤ 1 s), mas a opção pedida pelo roteiro ainda não existe nas configurações.
- Final B: o "novo funcionário" usa o corpo do jogador sem lanterna; não há modelo próprio.
- Exportação de release não testada.
