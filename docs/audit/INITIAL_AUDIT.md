# NIGHTSHIFT — Auditoria inicial (FASE 0) — PARCIAL

> **Limite desta auditoria:** feita **sem acesso ao código**. As fontes foram o `README.md` do projeto (versão de 05/11/2026) e a conversa de design compartilhada. Nenhum script foi lido, nenhum teste foi executado e o Godot não foi aberto.
> Tudo abaixo marcado como "declarado" vem do README e **precisa ser confirmado no repositório** antes da FASE 1.

## 1. Estado atual declarado

| Área | Estado declarado | Confirmação necessária |
|---|---|---|
| Engine | Godot **4.0** stable, GDScript, Forward+ (Vulkan) por causa do FogVolume | `project.godot`, versão do executável local |
| Capítulo 1 | 8 cenas, 3 puzzles, checkpoints, diário (J), tablet (Tab/M) | `docs/CHAPTER_1.md`, `-Mode test` |
| Capítulo 2 | 9 cenas, CAM-04/05, rede, gravações com pausa/avanço/zoom, decisão da porta prevista, investigação de Henrique, rota alternativa | `docs/CHAPTER_2.md` |
| Prédio | Térreo + 2º andar a 4,2 m, duas escadas, exterior completo | `docs/BUILDING_LAYOUT.md`, map revision 3 |
| CCTV | SubViewport único 640×360, só a câmera selecionada renderiza | Escala para 8 câmeras + CAM-00 |
| Inventário | Bolsa de serviço (I), chaves e peças automáticas, itens essenciais | Reaproveitar para fita, chave e cartão do subsolo |
| Save | Checkpoints com itens, documentos, portas, armário; migração de posição | Versão do schema, como as flags do cap. 2 são salvas |
| Áudio | Efeitos CC0, chuva, ventilação; vozes só legendadas | Sem dublagem: os caps. 3–5 dependem muito de voz |
| Testes | `-Mode check` (análise) e `-Mode test` (progressão do cap. 1 por posições controladas) | Cobertura do cap. 2? |
| Exportação | Sem export templates nem Steam | Fase 8 |

## 2. Conflitos entre o roteiro e o jogo implementado

| # | Conflito | Impacto | Proposta de menor impacto |
|---|---|---|---|
| C1 | O roteiro do cap. 3 cria um **terceiro andar**, mas a fachada implementada tem **dois pavimentos** | Alto (exterior, escadas, culling) | **[DECISÃO]** Tornar o 3º andar um **andar que não consta na planta**: a escada de serviço passa a subir mais um lance a partir do cap. 3; janelas com persianas fechadas/chuva opaca; a planta do tablet marca "SEM REGISTRO". Não mexe na fachada e vira pista da simulação. |
| C2 | O subsolo (cap. 5) não existe | Médio | Lance descendente da escada de serviço, fechado por porta trancada desde o cap. 1 ("Não tente acessar o subsolo"; disjuntor D). |
| C3 | Nome "Mêmesis" (código/README) × "MÍMESIS" (roteiro) | Baixo | MÍMESIS em todo texto visível; manter o nome técnico interno. |
| C4 | O reparo de energia do cap. 2 implementado (fusível, nota, chaves) difere do roteiro original (patch panel) | Baixo | Os caps. 3–5 citam apenas o resultado (CAM-04 restaurada, relatório 002), nunca o método. |
| C5 | As evidências do Final C dependem do "Relatório 002" do cap. 2 | Médio | Confirmar que ele entra no diário. Se saves antigos não o tiverem, o EvidenceManager reconstrói a evidência a partir do evento concluído `C2_S9_REPORT`. |
| C6 | Os puzzles do roteiro original (três salas do cap. 5) não eram dedutíveis: cada sala mostrava só dois atributos | Médio | Corrigido em `CHAPTER_05.md`: cada transmissão mostra os três atributos. |
| C7 | As quatro evidências do Final C são todas obrigatórias, então o final não seria "conquistado" | Médio | Corrigido em `ENDINGS.md`: cada evidência fornece um parâmetro do painel de exportação, que é opcional e precisa ser encontrado. |
| C8 | "Câmera externa" do cap. 4, cena 2, não existe | Baixo | Usar a CAM-02 enquadrando o visor de vidro da porta de emergência. |
| C9 | Vozes sem dublagem | Alto para o clímax | Legendas com identificação de falante e efeito de voz (estática/sobreposição) feito por processamento, até a dublagem. |

## 3. Sistemas necessários × existentes (a confirmar)

| Sistema do roteiro | Provável equivalente atual | Ação |
|---|---|---|
| ChapterManager / estados de cena | Progressão dos caps. 1–2 | Estender com caps. 3–5 |
| CCTVSystem | Terminal + SubViewport | CAM-06/07/08, CAM-00 simulada, feeds "falsos" |
| RecordingManager | Gravações do cap. 2 (pausa/avanço/zoom) | Ordenação de arquivos, gravação recursiva |
| EvidenceManager | Diário (J) + bolsa (I) | Marcar evidências-chave e derivar de eventos |
| BehaviorTracker | Flag `future_event_resisted` | Pequeno registro de escolhas + correspondência |
| WorldDistortionManager | Piscadas/apagão de luminárias | Loop do corredor, sala falsa, contenção |
| EndingManager | Inexistente | Novo, com elegibilidade calculada |
| Entidade por visibilidade | Vulto F3/F5 (FogVolume) | Reaproveitar com posições fixas |

## 4. Riscos técnicos

1. **Godot 4.0**: algumas APIs mudaram nas versões 4.1+ (ex.: nomes de propriedades de `VisibleOnScreenNotifier3D`, `Tween`). Não atualizar a engine junto com os capítulos.
2. **Loop do corredor** com teletransporte invisível: o fog volumétrico, a chuva e as sombras precisam ser idênticos nos dois módulos, senão o corte aparece.
3. **SubViewport**: CAM-00 + feeds das "três salas" pedem até três telas visíveis ao mesmo tempo no cap. 5. Renderizar em baixa taxa (ex.: 10 fps) as que não estão em foco.
4. **Saves**: subir a versão do schema; checkpoints antigos do cap. 2 devem cair no início do cap. 3.
5. **Conteúdo de voz**: o volume de diálogo dos caps. 3–5 é bem maior que o dos caps. 1–2.

## 5. Plano de execução proposto

1. **Confirmar esta auditoria no código** (leitura do repositório, `-Mode check`, `-Mode test`). Atualizar este arquivo com o que for real.
2. FASE 1: corrigir bloqueios encontrados; subir a versão do save.
3. FASE 2: Capítulo 3 em `feature/chapter-03` — primeiro o andar sem registro e as cenas 1–4, depois 5–8.
4. FASE 3: Capítulo 4 em `feature/chapter-04`.
5. FASE 4–5: Capítulo 5 e finais em `feature/chapter-05` e `feature/endings`.
6. FASE 6+: integração, desempenho, acessibilidade, build.

## 6. Testes executados

Nenhum. Esta versão não teve acesso ao repositório nem ao Godot.
