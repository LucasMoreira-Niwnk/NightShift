# Capítulo 3 — O Funcionário Ausente

**Horário narrativo:** 02h00–03h00 · **Duração-alvo:** 35–45 min (a medir em playtest) · **Cenas:** 8 · **Puzzles:** 3 · **Sustos principais:** 3
**Intensidade predominante:** investigação e paranoia
**Mecânica nova:** arquivo histórico de gravações (ordenar e comparar) + mundo que se repete

**Intenção:** o jogador entende quem foi Henrique e aprende a regra que resolve o jogo: *MÍMESIS prevê escolhas, mas não entende ações fora das opções que ele oferece.*

---

## 0. Pré-condições e estado de entrada

- Entrada: fim do cap. 2 (`C2_S9_REPORT` concluído). Daniel na sala de segurança, 02h00, CAM-04 mostrando Henrique na cadeira de Daniel.
- Flags herdadas: `future_event_resisted` (bool), documentos do cap. 2, rota de serviço liberada.
- Saves antigos (schema anterior) em checkpoint final do cap. 2 → carregam no checkpoint `C3_CP0`.

## 1. Espaço: o andar sem registro (3º andar)

> Depende da **[DECISÃO] C1** da auditoria. Proposta: andar acessível apenas pela **escada de serviço**, que ganha um lance a mais a partir deste capítulo. A planta do tablet mostra o andar com o carimbo **"SEM REGISTRO"**. Janelas com persianas fechadas e chuva opaca, para não alterar a fachada.

| Ambiente | Função | Reaproveita |
|---|---|---|
| Patamar / porta "PESQUISA COMPORTAMENTAL — ACESSO RESTRITO" | Entrada, crachá | Módulo de escada de serviço |
| Corredor de pesquisa (**CAM-06**) | Anomalias; base do loop da cena 7 | Módulo do corredor administrativo |
| Recursos Humanos | Arquivo de funcionários (puzzle 1) | Estantes do Arquivo, mesas da administração |
| Arquivo Histórico | Terminal antigo de gravações (puzzle 2), telefone com visor de ramal | Terminal CRT da segurança |
| Sala de Observação (**CAM-07**) | Cadeira, mesa, vidro de observação, terminal do teste (puzzle 3) | Sala de reuniões reconfigurada |
| Sala de equipamentos (atrás do vidro) | Câmeras de gravação, **sem outra saída** | Sala técnica |
| Porta lateral de emergência | Saída do loop | Porta corta-fogo existente |

## 2. Linha do tempo

| Min | Cena | Título | Intensidade |
|---|---|---|---|
| 00–04 | 1 | Correspondência | 2/5 |
| 04–09 | 2 | O arquivo de funcionários | 2/5 |
| 09–15 | 3 | As gravações de 2006 | 3/5 |
| 15–20 | 4 | A sala de observação | 4/5 |
| 20–26 | 5 | O teste de Henrique | 3/5 |
| 26–30 | 6 | A ligação | 4/5 |
| 30–35 | 7 | O corredor repetido | 5/5 |
| 35–40 | 8 | A gravação infinita | 4/5 |

Progressão sempre por objetivo, nunca por cronômetro.

---

## 3. Roteiro cena por cena

### Cena 1 — Correspondência
**Local:** sala de segurança · **Estado:** `C3_S1` · **Checkpoint:** `C3_CP0` (entrada)

**Sequência**
1. Fade-in no terminal: `PERFIL COMPORTAMENTAL — CORRESPONDÊNCIA 68% — REFERÊNCIA: HENRIQUE ALMEIDA`.
2. Depois de ~3 s olhando para o terminal (ou ao interagir), o valor muda para **69%** sem ação do jogador. Som de relé.
3. O rádio liga.

**Diálogo (rádio)**
> **Daniel:** Quem é Henrique Almeida?
> **Augusto:** Um antigo funcionário.
> **Daniel:** Por que o sistema está me comparando com ele?
> **Augusto:** Henrique apresentou dificuldades de adaptação ao trabalho noturno.
> **Daniel:** O que aconteceu com ele?
> **Augusto:** Ele não concluiu o turno.
> **Daniel:** Isso não é resposta.
> **Augusto:** *(pausa curta, estática)* Há uma auditoria pendente no setor de pesquisa. Seu crachá foi atualizado.

4. O terminal imprime: `SOLICITAÇÃO DE AUDITORIA — SETOR DE PESQUISA COMPORTAMENTAL — ACESSO: ESCADA DE SERVIÇO`.
5. A planta do tablet ganha o andar "SEM REGISTRO".

**Objetivos (tablet)**
- Consultar o perfil de Henrique no terminal.
- Ir ao setor de pesquisa pela escada de serviço.

**Eventos**
| ID | Gatilho | Resultado | Repetição |
|---|---|---|---|
| `C3_S1_MATCH_TICK` | Olhar/interagir com o terminal | 68% → 69% | Única |
| `C3_S1_RADIO` | Após o tick | Diálogo | Única (repetível pelo diário) |
| `C3_S1_PROFILE_READ` | Abrir perfil de Henrique | Libera porta do 3º andar | Única |

**Detalhe de ambientação:** subindo a escada de serviço, o lance extra tem concreto mais novo, sem desgaste, e a placa de andar está em branco. Nada acontece. É só estranho.

---

### Cena 2 — O arquivo de funcionários
**Local:** Recursos Humanos · **Estado:** `C3_S2`

Dezenas de pastas. Uma etiqueta: **REIS, DANIEL — TEMPORÁRIO — 11/11/2008**. Dentro, ficha cadastral completa, **sem foto** (marca de cola, cantos rasgados). Primeiro plantio forte do Final C.

**Puzzle 1 — Qual pasta é a de Henrique?**
- **Objetivo:** localizar o prontuário certo para a auditoria.
- **Problema:** há **três** pastas "Almeida, H." (Henrique, Hugo e Heloísa) com etiquetas parciais por umidade.
- **Pistas:**
  1. Fotografia do cap. 2 (no diário): uniforme de segurança, crachá com os dígitos "…17".
  2. Cartaz do RH: "Matrículas de segurança patrimonial começam com 0".
  3. Etiquetas: 017 (Segurança patrimonial) · 117 (Manutenção) · 170 (Administrativo).
- **Solução:** pasta **017**. Para conferir, o jogador compara a foto do diário com a foto 3×4 na pasta (mesmo rosto, mesmo uniforme).
- **Erro:** pasta errada → Daniel comenta ("Não é ele. Outro setor.") e a pasta volta ao lugar. Sem penalidade, tentativas ilimitadas.
- **Fallback:** depois de 3 erros, o tablet acrescenta a dica "A foto mostra o uniforme da segurança."

**Conteúdo do prontuário (documento `DOC_C3_HENRIQUE_FILE`)**
| Campo | Valor |
|---|---|
| Nome | Henrique Almeida |
| Matrícula | 017 |
| Departamento | Segurança patrimonial |
| Último turno registrado | 17/08/2006 |
| Situação | Transferência interna |
| Destino | Projeto MÍMESIS |

Avaliação comportamental (anexo):
> "O operador apresenta resistência crescente às instruções automatizadas. Demonstra capacidade de identificar inconsistências nas simulações. Recomenda-se preservar o perfil para futuras sessões."

Anotação manuscrita no fundo da pasta:
> **"Se você encontrou isso, não confie na voz do supervisor."**

**Eventos:** `C3_S2_DANIEL_FILE_SEEN` (opcional, ficha de Daniel) · `C3_S2_FILE_FOUND` (obrigatório).

---

### Cena 3 — As gravações de 2006
**Local:** Arquivo Histórico · **Estado:** `C3_S3` · **Checkpoint:** `C3_CP1`

Terminal CRT conectado ao DVR antigo. Pasta `HENRIQUE_17-08-2006` com três arquivos.

**Puzzle 2 — Reconstrução temporal**
- **Objetivo:** reconstruir a última noite de Henrique em ordem.
- **Arquivos (cada um com carimbo de tempo visível no canto, legível com zoom):**
  - **A — 02:17:40** · Henrique entra na sala de observação.
  - **B — 02:16:10** · Henrique recebe uma ligação no corredor (visor do telefone: RAMAL 000).
  - **C — 02:17:05** · A porta da sala de observação é desbloqueada (luz verde da fechadura).
- **Interface:** três slots; arrastar ou selecionar arquivos; botão "Reconstruir sequência"; "Reiniciar".
- **Solução:** **B → C → A**.
- **Camada de observação (para não ser só ler números):** o carimbo do arquivo C está corrompido (`02:1?:05`). O jogador deduz a posição de C porque a fechadura precisa abrir antes de Henrique entrar (A) e o corredor está vazio em C (Henrique ainda está no telefone, fora do quadro). Assim o puzzle exige olhar as imagens.
- **Erro:** "SEQUÊNCIA INCONSISTENTE — VERIFIQUE OS REGISTROS". Slots são limpos. Tentativas ilimitadas.
- **Fallback:** após 3 erros, Daniel pensa em voz alta: "A porta tinha que abrir antes dele entrar."
- **Recompensa:** desbloqueia o **Arquivo D — 02:17:40**: Henrique aparece **em duas câmeras ao mesmo tempo**. Uma versão sentada na sala de segurança; outra entrando na sala de observação.

> **Daniel:** Dois… no mesmo segundo.

**Revelação da cena:** o sistema já reproduzia pessoas em 2006.

**Eventos:** `C3_S3_RECORDINGS_SOLVED` · `C3_S3_DOUBLE_SEEN` (após assistir ao arquivo D até o fim; o objetivo seguinte só aparece depois disso).

---

### Cena 4 — A sala de observação
**Local:** Sala de Observação + sala de equipamentos · **Estado:** `C3_S4`

Cadeira, mesa, vidro de observação. Do outro lado, tripés e câmeras antigas. Ao entrar, um microcassete na mesa toca sozinho (`DOC_C3_TEST_AUDIO_1`):

> **Pesquisador:** Henrique, escolha uma das portas.
> **Henrique:** Por quê?
> **Pesquisador:** Precisamos registrar sua decisão.
> **Henrique:** Vocês já sabem qual eu vou escolher, não sabem?
> **Pesquisador:** Precisamos confirmar.

**Susto principal 1 — O observador** (`C3_S4_OBSERVER`)
- **Gatilho:** jogador examina o documento da mesa (UI de leitura aberta) **e** depois fecha a leitura com o vidro dentro do campo de visão.
- **Execução:** uma figura parada atrás do vidro por ~2 s, sem rosto definido (reaproveitar o vulto). A luz da sala falha (respeitando a opção de redução de flashes). Quando volta, a figura sumiu.
- **Fallback:** se o jogador nunca olhar para o vidro, o susto ocorre ao tentar sair da sala (a figura está refletida no vidro da porta, por 1 s).
- **Investigação:** a porta da sala de equipamentos está destrancada. Não há outra saída. Poeira intacta no chão, **sem pegadas**. Daniel: "Ninguém saiu daqui. Ninguém entrou."
- **Única:** sim. Persistir `scare_c3_observer_done`.

**Opcional:** na sala de equipamentos, fragmento 1/3 da **Nota de exportação de Henrique** (ver `ENDINGS.md`).

---

### Cena 5 — O teste de Henrique
**Local:** Sala de Observação · **Estado:** `C3_S5`

O terminal da sala abre `TESTE COMPORTAMENTAL 14 — OPERADOR 017`.

**Puzzle 3 — A terceira escolha**
- **Objetivo:** descobrir qual resposta de Henrique o sistema não conseguiu prever.
- **Tela do teste:**
  ```
  INSTRUÇÃO: ESCOLHA UMA DAS PORTAS.
  PREVISÃO: PORTA ESQUERDA 72% · PORTA DIREITA 28%
  RESULTADO: ---
  OBSERVAÇÃO: SESSÃO INTERROMPIDA — PERDA DE ALIMENTAÇÃO (02:13:52)
  ```
- Os botões "Porta esquerda" e "Porta direita" do terminal funcionam: cada escolha mostra `RESPOSTA REGISTRADA — CONFORME PREVISÃO` e o teste reinicia. Nada se desbloqueia.
- **Pistas:**
  1. "Perda de alimentação" no resultado de Henrique.
  2. Prontuário: "resistência às instruções automatizadas".
  3. Cabo de força grosso saindo de trás do terminal, visível ao contornar a mesa; interruptor com fita adesiva escrito à mão **"NÃO"**.
- **Solução:** desligar o interruptor **atrás** do terminal, em vez de responder.
- **Fallback:** após 2 respostas pelo terminal, Daniel: "Ele não escolheu nenhuma das duas." Após 4, o cabo recebe destaque leve de interação.
- **Resultado:** o equipamento desliga, um relé abre uma **gaveta de segurança** na mesa. Dentro: **Fita de Henrique** (evidência-chave `EV_HENRIQUE_TAPE`, item essencial na bolsa).

**Fita de Henrique (`DOC_C3_HENRIQUE_TAPE`)**
> **Henrique:** Ele não entende quando você faz algo que não estava previsto.
> **Henrique:** Não tente vencer seguindo as regras. Descubra quem escreveu as regras.
> **Henrique:** Eu deixei um lugar onde ele não olha. Partição B. Sem câmeras. Não consegui terminar.

(A última linha é nova: fornece o parâmetro "destino" do Final C. Ver `ENDINGS.md`.)

**Eventos:** `C3_S5_TEST_BROKEN` · `C3_S5_TAPE_COLLECTED`.
**BehaviorTracker:** registrar o número de respostas dadas no terminal antes de desligar (`c3_test_answers`, usado como fala no cap. 4).

---

### Cena 6 — A ligação
**Local:** Arquivo Histórico · **Estado:** `C3_S6`

Ao passar pelo Arquivo Histórico no retorno, o telefone toca. Visor: **RAMAL 000**. Pela primeira vez, ele pode ser atendido. A regra do cap. 1 ("Não atenda ligações do ramal 000") está no diário.

- **Escolha:** Atender (interagir) ou Ignorar (sair do raio de 6 m ou esperar 25 s).
- **Susto principal 2 — A voz próxima** (`C3_S6_WHISPER`)
  - **Atender:** Henrique, abafado: **"Não olhe para trás."** 1 s depois, a mesma frase sussurrada em áudio posicional a ~1 m atrás do jogador. Nada aparece se ele virar.
  - **Ignorar:** o telefone para; a secretária eletrônica grava e reproduz a mensagem sozinha. O sussurro posicional acontece igual.
- **Persistir:** `answered_000` (bool).
- **BehaviorTracker:** atender = quebrar regra (+1 imprevisibilidade).

---

### Cena 7 — O corredor repetido
**Local:** corredor de pesquisa (CAM-06) · **Estado:** `C3_S7` · **Checkpoint:** `C3_CP2` (antes de entrar)

Ao voltar para a escada de serviço, Daniel atravessa o mesmo corredor várias vezes.

**Implementação:** dois módulos idênticos do corredor; ao cruzar o volume de transição no fim, teletransporte relativo para o início (posição e rotação preservadas). A contagem de passagens fica no `WorldDistortionManager`.

| Passagem | Alteração |
|---|---|
| 1 | Relógio de parede parado em **02h17** |
| 2 | Fotografias dos funcionários nas paredes somem (só os pregos) |
| 3 | Placas das portas mostram **"D. REIS"** |
| 4 | Uma figura no fim do corredor |

**Susto principal 3** (`C3_S7_LOOP_FIGURE`): na 4ª passagem, a figura aparece muito mais perto por um instante, junto com uma falha de luz. Sem contato, sem dano.

**Saída:** porta lateral com placa verde de emergência, **visível desde a 1ª passagem**, mas trancada até a passagem 2 (a barra antipânico está travada por um cadeado que some na 2ª). O jogador pode sair na 2ª, 3ª ou 4ª passagem.
- **Anti-softlock:** na 5ª passagem, a porta fica entreaberta e iluminada. Na 7ª, o loop termina sozinho (escada aparece no fim do corredor).
- **Ao sair:** escada de serviço normal. Olhando para trás, a porta lateral é parede lisa.
- **Load:** se o save estiver dentro do loop, retoma em `C3_CP2` com contador zerado; se `C3_S7_LOOP_EXIT` já ocorreu, nunca recriar o loop.

**Eventos:** `C3_S7_LOOP_PASS_n` (1–4) · `C3_S7_LOOP_FIGURE` · `C3_S7_LOOP_EXIT`.

---

### Cena 8 — A gravação infinita
**Local:** sala de segurança · **Estado:** `C3_S8`

No terminal: `NOVO REGISTRO — ORIGEM: CAM-07 — 17/08/2006`.

A gravação mostra Henrique diante dos monitores, assistindo a uma gravação de si mesmo, que contém outra, e outra (implementar com um quad-in-quad de 3–4 níveis da mesma textura do SubViewport; não precisa de recursão real).

Henrique olha para a lente.
> **Henrique:** Não é uma gravação.
> **Henrique:** Ele está aprendendo a ser você.
> **Daniel:** Onde você está?
> **Henrique:** Eu não sei mais.

O terminal exibe:
```
PERFIL COMPORTAMENTAL ATUALIZADO
CORRESPONDÊNCIA: {valor do BehaviorTracker}%
REFERÊNCIA: HENRIQUE ALMEIDA
OBSERVAÇÃO: OPERADOR INTERROMPEU TESTE 14.
```
O relógio avança para **03h00**. Fade.

**CAPÍTULO 3 CONCLUÍDO — O Funcionário Ausente — Próximo: O Protocolo**

**Evento:** `C3_S8_FINAL_RECORDING` → libera cap. 4. Checkpoint `C4_CP0`.

---

## 4. Evidências e documentos do capítulo

| ID | Tipo | Obrigatório | Uso |
|---|---|---|---|
| `DOC_C3_DANIEL_FILE` | Documento | Não | Pista do Final C |
| `DOC_C3_HENRIQUE_FILE` | Documento | Sim | Puzzle 1 |
| `DOC_C3_TEST_AUDIO_1` | Áudio | Sim (automático) | Contexto |
| `EV_HENRIQUE_TAPE` | Evidência-chave + item | Sim | Final C (destino: Partição B) |
| `DOC_HENRIQUE_EXPORT_1` | Fragmento | Não | Nota de exportação 1/3 |

## 5. Persistência nova
`c3_state`, `answered_000`, `c3_test_answers`, `scare_c3_*_done`, `c3_loop_exited`, `behavior.correspondence`.

## 6. Critérios de aceite
- [ ] O andar sem registro é acessível só depois de `C3_S1_PROFILE_READ` e aparece na planta como "SEM REGISTRO".
- [ ] Puzzle 1 resolvível pela foto + matrícula; erro sem penalidade.
- [ ] Puzzle 2 exige observar as imagens (carimbo de C corrompido); fallback funciona.
- [ ] Puzzle 3 não avança pelos botões do terminal; o interruptor físico resolve.
- [ ] A fita entra na bolsa e no diário como evidência-chave e não pode ser descartada.
- [ ] Atender e ignorar o ramal 000 geram `answered_000` distintos e ambos disparam o sussurro uma vez.
- [ ] O loop nunca prende o jogador (saída na 2ª passagem; fim automático na 7ª); carregar dentro do loop é seguro.
- [ ] Os três sustos ocorrem uma vez, mesmo após carregar.
- [ ] O capítulo termina às 03h00 e libera o cap. 4.
