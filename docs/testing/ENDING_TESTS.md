# Testes dos finais

Status: **planejados, não executados**.

| ID | Pré-condição | Ação | Esperado |
|---|---|---|---|
| E-01 | Cap. 5 sem exportação preparada | Abrir terminal final | Somente A e B |
| E-02 | Exportação preparada, 4 evidências | Abrir terminal final | A, B e C |
| E-03 | Exportação preparada, uma evidência removida à força (debug) | Abrir terminal final | Só A e B; aviso no log (não deveria ocorrer em jogo normal) |
| E-04 | Qualquer | Escolher A | Sequência de desligamento, Henrique "Obrigado", recepção, ponto de ônibus, congelamento CCTV, créditos |
| E-05 | Qualquer | Escolher B | Relógio 00h00, NOVO OPERADOR, epílogo jogável com a voz de Daniel, créditos |
| E-06 | E-02 | Escolher C | Dissolução, sala branca sem câmeras, arquivo final, créditos |
| E-07 | Após qualquer final | Carregar `C5_CP_DECISION` | Volta antes da confirmação; pode escolher outro |
| E-08 | Ver os 3 finais | Menu | `endings_seen` registra os três |
| E-09 | Cancelar na confirmação | — | Volta ao terminal sem efeitos |
| E-10 | Pausar durante cada epílogo | — | Retoma; créditos rodam até o fim |
| E-11 | Build exportada | Repetir E-04 a E-06 | Mesmo resultado fora do editor |

## Cobertura das evidências
- [ ] Cada evidência-chave pode ser obtida jogando normalmente (sem debug).
- [ ] Cada uma aparece no diário com título e texto legíveis.
- [ ] Reconstrução a partir do evento funciona para as cinco.
- [ ] Os três fragmentos da Nota de exportação são opcionais e não bloqueiam nada.
