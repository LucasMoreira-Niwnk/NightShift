# Testes de progressão — Capítulos 3, 4 e 5

Status: **planejados, não executados**. Marcar data, build e resultado ao rodar.
Automação: estender o `-Mode test` existente (posições controladas + emissão direta de eventos). Os casos "manual" exigem jogar.

## 1. Caminho feliz (automatizável)

| ID | Passos | Esperado |
|---|---|---|
| P3-01 | Carregar `C3_CP0`, emitir eventos C3_S1…C3_S8 na ordem | Capítulo termina às 03h00; `C4_CP0` gravado |
| P4-01 | Carregar `C4_CP0`, emitir C4_S1…C4_S8 com `exit_door_choice` = obey, resist e investigate (3 execuções) | 3 conclusões; flag persiste; fala da cena 8 muda |
| P5-01 | Carregar `C5_CP0`, emitir C5_S1…C5_S7 | Terminal oferece A e B; sem C |
| P5-02 | Igual a P5-01 + `C5_S6_EXPORT_UNLOCKED` | Terminal oferece A, B e C |

## 2. Puzzles

| ID | Puzzle | Casos |
|---|---|---|
| PZ3-1 | Pasta de Henrique | Pasta 117 e 170 → erro sem penalidade; 3 erros → dica; 017 → sucesso |
| PZ3-2 | Ordem das gravações | Todas as 6 permutações; só B→C→A passa; 3 erros → fala de dica |
| PZ3-3 | Terceira escolha | Botões do terminal nunca resolvem; 4 respostas → destaque do cabo; interruptor → gaveta |
| PZ4-1 | Porta de emergência | Cada uma das 3 decisões avança |
| PZ4-2 | CAM-00 | As 3 ações em qualquer ordem, com e sem estar no terminal (monitor físico) |
| PZ4-3 | Validação | Perguntas infinitas; dicas na 5ª e 8ª; só o quadro físico encerra |
| PZ5-1 | Documentos do incidente | Ordem errada → reset; certa → áudio |
| PZ5-2 | Três salas | A e C levam à sala de simulação e voltam; B abre o núcleo |
| PZ5-3 | Exportação | Cada campo errado gera a mensagem certa; combinação correta prepara a exportação |

## 3. Comportamentos inesperados (manual)

Para cada capítulo, testar:
- [ ] Ignorar todos os documentos opcionais (deve concluir).
- [ ] Interagir fora de ordem (ex.: tentar a gaveta antes do teste; teclado da manutenção antes da cena 5).
- [ ] Sair da sala durante um susto (observador, ocupante, reconhecimento).
- [ ] Ficar parado 2 min em cada cena (fallbacks aparecem; contenção: entidade recua).
- [ ] Olhar para o lado oposto durante cada susto (fallback do observador; sussurro posicional).
- [ ] Interagir 20× com o mesmo objeto (eventos idempotentes, sem duplicar itens).
- [ ] Pausar durante diálogos, susto e loop (retoma sem perder legenda/evento).
- [ ] Salvar/carregar perto de cada transição de cena e dentro do loop.
- [ ] Tentar áreas bloqueadas (subsolo antes do cap. 5; 3º andar antes de `C3_S1_PROFILE_READ`).
- [ ] Errar cada puzzle 10 vezes seguidas.

## 4. Saves

| ID | Caso | Esperado |
|---|---|---|
| S-01 | Save antigo no fim do cap. 2 | Carrega em `C3_CP0` |
| S-02 | Save antigo sem `EV_DIVERGENCE_REPORT` mas com `C2_S9_REPORT` | Evidência reconstruída, aviso no log |
| S-03 | Carregar cada checkpoint C3_CP0–2, C4_CP0–3, C5_CP0–2, C5_CP_DECISION | Posição segura, portas corretas, sustos não repetem |
| S-04 | Save dentro do loop | Retoma em `C3_CP2`, contador zerado |
| S-05 | Save após `C3_S7_LOOP_EXIT` | Loop nunca reaparece |
| S-06 | Save após `C4_S5_VOICE_CUT` | Legendas do sistema como "MÍMESIS" |
| S-07 | Apagão da contenção salvo | Restaura luzes de emergência, não o apagão total |

## 5. CCTV

- [ ] CAM-01 a CAM-08 alternam; zoom funciona nas novas.
- [ ] CAM-00 só existe a partir de `C4_S3`; some ou fica estática após a cena 3 (decidir e documentar).
- [ ] Só uma câmera renderiza por vez fora do puzzle das três salas; lá, as telas sem foco em taxa reduzida.
- [ ] Estados das câmeras restaurados após carregar.
