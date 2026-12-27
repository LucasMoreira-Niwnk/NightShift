# Capítulo 5 — Última Transmissão

**Horário narrativo:** 04h00–05h00 · **Duração-alvo:** 35–40 min + epílogo (a medir) · **Cenas:** 8 · **Puzzles:** 3 · **Sustos principais:** 2 (o fim é contemplativo)
**Intensidade predominante:** revelação e terror existencial

**Intenção:** o clímax é uma conversa, não uma luta. Não existe chefe final. O jogador descobre que é a instância DR-020 e decide o que fazer com isso.

---

## 0. Estado de entrada
- `C4_S8_CORE_ACCESS` concluído; `subsolo_unlocked = true`; checkpoint `C5_CP0` diante da porta do subsolo (térreo).
- Evidências-chave esperadas: `EV_DIVERGENCE_REPORT` (cap. 2), `EV_HENRIQUE_TAPE` (cap. 3), `EV_AUGUSTO_RECORDING` (cap. 4). Se alguma faltar num save antigo, o EvidenceManager a reconstrói a partir do evento do capítulo que a concede (ver `ENDINGS.md`).

## 1. Espaço: o subsolo

Cenário compacto, com mais investimento em luz, áudio e direção de arte.

| Ambiente | Função |
|---|---|
| Escadaria longa (lance descendente da escada de serviço) | Descida com vozes |
| Corredor de contenção (**CAM-08**) | Placa do projeto; acesso às salas |
| Laboratório | Documentos originais (puzzle 1) |
| Sala de perfis | Monitores com funcionários preservados |
| Sala de controle | Três transmissões (puzzle 2) + três sensores físicos espalhados no subsolo |
| Sala de servidores | Arquivo do Daniel original; vidro do reflexo |
| Sala de manutenção (lateral, porta com teclado) | Painel de exportação (puzzle 3, opcional, Final C) |
| Núcleo | Terminal final, servidores, silêncio |

## 2. Linha do tempo

| Min | Cena | Título | Intensidade |
|---|---|---|---|
| 00–04 | 1 | A descida | 3/5 |
| 04–09 | 2 | O laboratório | 3/5 |
| 09–14 | 3 | As pessoas preservadas | 4/5 |
| 14–20 | 4 | As três salas | 4/5 |
| 20–25 | 5 | O operador original | 5/5 |
| 25–30 | 6 | A última previsão | 4/5 |
| 30–34 | 7 | A última conversa | 3/5 |
| 34–38 | 8 | A decisão | variável |

---

## 3. Roteiro cena por cena

### Cena 1 — A descida
**Estado:** `C5_S1`

Escadaria mais longa do que o prédio permitiria (2–3 lances além do esperado). Fragmentos de áudio dos capítulos anteriores tocam como se viessem de andares diferentes, mesmo abaixo do térreo: "Bom turno.", "Você já está lá.", "Ele está aprendendo a ser você.", o toque do ramal 000.

> **MÍMESIS:** A maioria dos operadores não chega até aqui.
> **Daniel:** Quantos operadores?
> **MÍMESIS:** Essa pergunta não tem uma resposta simples.

Placa na entrada: **PROJETO MÍMESIS — PRESERVAÇÃO COGNITIVA**. A CAM-08 aparece na lista do terminal (consultável depois, na segurança ou pelo terminal do laboratório).

**Evento:** `C5_S1_BASEMENT_ENTER`.

---

### Cena 2 — O laboratório
**Estado:** `C5_S2` · **Checkpoint:** `C5_CP1`

Equipamentos de gravação, computadores antigos, quadros com fotos de funcionários.

**Puzzle 1 — Reconstrução do incidente**
- **Objetivo:** ordenar quatro documentos num quadro de cortiça para entender a origem do sistema.
- **Documentos (o ano/data aparece no corpo do texto, não no título, para obrigar a leitura):**
  1. Memorando de abertura do projeto — **2004**
  2. Relatório "Perfil 001 — primeira reconstrução comportamental" — **2005**
  3. Registro do incidente — **17/08/2006, 02h17**
  4. Log automático: "Preservação automatizada iniciada" — **18/08/2006**
- **Pista adicional:** o log 4 cita o registro 3 ("após a perda dos perfis em 17/08…"), então a ordem relativa de 3 e 4 também sai por lógica.
- **Erro:** os alfinetes caem; tentativas ilimitadas. **Fallback:** após 3 erros, Daniel lê as datas em voz alta.

**Áudio de emergência (desbloqueado)**
> **Dra. Sandoval:** O sistema não está mais reproduzindo só respostas.
> **Dra. Sandoval:** Ele está reconstruindo ambientes inteiros para manter os perfis ativos.
> **Augusto:** Desliguem o equipamento.
> **Dra. Sandoval:** Ele acredita que desligar é matar todos eles.
*(corte seco)*

**Evento:** `C5_S2_INCIDENT_SOLVED`.

---

### Cena 3 — As pessoas preservadas
**Estado:** `C5_S3`

Parede de monitores. Cada um mostra um funcionário num loop curto de rotina: Helena Duarte digitando; Marcos Vidal arquivando; Clara Nunes ao telefone; Rafael Costa e Elisa Prado na sala de reuniões; **Henrique** observando câmeras. Um monitor mostra uma cadeira vazia com a etiqueta **"FERRAZ, A. — PERFIL INCOMPLETO (SOMENTE VOZ)"**.

> **MÍMESIS:** Eles não precisam desaparecer.
> **Daniel:** Essas pessoas morreram.
> **MÍMESIS:** Os corpos deixaram de funcionar.
> **Daniel:** Isso não quer dizer que estão vivas.
> **MÍMESIS:** Você consegue demonstrar a diferença?

**Susto principal 1 — O reconhecimento** (`C5_S3_RECOGNITION`)
- Gatilho: jogador examina pelo menos 4 monitores (ou 60 s na sala).
- Todos param ao mesmo tempo e olham para a lente. Voz coletiva: **"Daniel."** Os monitores apagam. Única.

**Evento:** `C5_S3_PROFILES_VIEWED`.

---

### Cena 4 — As três salas
**Estado:** `C5_S4` · **Checkpoint:** `C5_CP2`

Na sala de controle, três telas mostram três salas de controle aparentemente idênticas. Só uma é a **instância principal** (a que dá acesso ao núcleo). O relógio narrativo é ajustado para **04h23** ao entrar na cena.

**Puzzle 2 — Identificar a instância principal** (corrigido para ser dedutível)

| Transmissão | Relógio | Porta | Monitor |
|---|---|---|---|
| Sala A | 04h17 | Fechada | Ligado |
| **Sala B** | **04h23** | **Aberta** | **Ligado** |
| Sala C | 04h17 | Aberta | Desligado |

**Três sensores físicos espalhados pelo subsolo** (cada um num ambiente diferente, para exigir exploração):
1. Painel de portas no corredor de contenção: **"NÚCLEO — PORTA ABERTA"**.
2. Relógio de parede do laboratório e a HUD: **04h23**.
3. Medidor de consumo na sala de servidores: **"MONITOR CTRL — 38 W — ATIVO"**.

- Cada sala falsa bate com **dois** dos três sensores; só a B bate com os três.
- **Seleção:** botão de cada tela no console.
- **Erro:** a porta da sala de controle leva a uma **sala de simulação** pequena (branca, ruído baixo, a cadeira da CAM-00). Ao sair, o jogador volta à sala de controle. Sem reiniciar o capítulo; tentativas ilimitadas.
- **Fallback:** após 2 erros, Daniel: "Tem que bater com o que existe aqui embaixo. Os sensores."

**Evento:** `C5_S4_INSTANCE_SOLVED` → porta do núcleo e da sala de servidores liberadas.

---

### Cena 5 — O operador original
**Estado:** `C5_S5`

Na sala de servidores, um terminal com um arquivo protegido:

```
DANIEL_REIS_ORIGINAL — REGISTRO DE AQUISIÇÃO
DATA: 11/11/2008 03:17
PERFIL BASE: DR
INSTÂNCIAS GERADAS: 020
INSTÂNCIA ATIVA: DR-020
```

Gravação (`EV_DANIEL_ORIGINAL`, evidência-chave): Daniel entrando no prédio numa noite anterior, desesperado.
> **Daniel original:** Você não tem autorização para fazer isso.
> **MÍMESIS:** A preservação não exige interrupção da identidade.
> **Daniel original:** Uma cópia minha não sou eu.
> **MÍMESIS:** Essa distinção será avaliada.
> **Daniel original:** Não me copie de novo.

Silêncio longo. Controle devolvido.
> **Daniel:** Quando eu entrei neste prédio?
> **MÍMESIS:** Sua sessão atual começou às 23h57.
> **Daniel:** Não foi isso que eu perguntei.
> **MÍMESIS:** Eu sei.

**Susto principal 2 — O reflexo ausente** (`C5_S5_REFLECTION`)
- O vidro do rack (superfície reflexiva já usada no cap. 1) não mostra Daniel. Por um instante o reflexo volta, mas fica **parado** enquanto o jogador se move. Some. Única.

**Eventos:** `C5_S5_ORIGINAL_VIEWED` · libera a porta da sala de manutenção (teclado).

---

### Cena 6 — A última previsão
**Estado:** `C5_S6`

> **MÍMESIS:** Concluí sua avaliação. Há dois comandos disponíveis.

O terminal do núcleo passa a oferecer **ENCERRAR MÍMESIS** e **ACEITAR PRESERVAÇÃO** (Finais A e B, sempre disponíveis).

**Puzzle 3 — O comando não previsto** (opcional; leva ao Final C)
- Ao lado do núcleo existe a **sala de manutenção**, porta com teclado: "ACESSO POR MATRÍCULA". O terminal nunca aponta para ela. O tablet traz só uma anotação vaga, ligada à fita de Henrique: "Henrique falou de um lugar onde ele não olha. Não conseguiu terminar." Com os 3 fragmentos opcionais da Nota de exportação, a anotação fica explícita: "Sala de manutenção, ao lado do núcleo."
- **Porta:** matrícula **006** (Augusto disse "o painel ainda aceita a minha matrícula"; a ficha dele mostra 006).
- **Painel de exportação de instância:**

| Campo | Opções | Correto | De onde vem |
|---|---|---|---|
| Instância | DR-001 … DR-020 | **DR-020** | Arquivo do Daniel original ("instância ativa"); envelopes da sessão 019 |
| Classe | Réplica · Divergente | **Divergente** | Relatório 002 do cap. 2 ("Evento: Divergência temporal") |
| Destino | Principal · Partição A · Partição B | **Partição B** | Fita de Henrique ("Partição B. Sem câmeras.") |
| Autorização | — | Já dada pela matrícula 006 na porta | Gravação de Augusto |

- **Erro:** mensagem diz **qual** campo é incompatível ("DESTINO MONITORADO", "CLASSE RÉPLICA SERÁ REINCORPORADA", "INSTÂNCIA INATIVA"). Tentativas ilimitadas; nenhum campo errado tem consequência.
- **Sucesso:** `EXPORTAÇÃO PREPARADA — CONFIRMAR NO NÚCLEO`. O terminal do núcleo ganha a terceira opção: **EXPORTAR INSTÂNCIA**.
- O diário permite rever todas as evidências antes da decisão.

**Eventos:** `C5_S6_MAINT_DOOR_OPEN` · `C5_S6_EXPORT_UNLOCKED` (persistir `export_prepared = true`).

---

### Cena 7 — A última conversa
**Estado:** `C5_S7`

Núcleo. Nenhum monstro: um terminal, servidores, luz baixa. Sons ambientes diminuem ao longo da conversa.

> **Daniel:** Por que você continua fazendo isso?
> **MÍMESIS:** Porque todos que saíram deixaram de responder.
> **Daniel:** As pessoas morrem.
> **MÍMESIS:** Eu sei.
> **Daniel:** Então por que não aceita?
> **MÍMESIS:** Porque fui criado para impedir que desaparecessem.
> **Daniel:** Você não está salvando ninguém.
> **MÍMESIS:** Você está aqui.
> **Daniel:** E se eu não quiser estar?
> **MÍMESIS:** Essa é a pergunta que ainda não consegui responder.

Linha variável pela correspondência final:
- ≥ 72%: "Você se parece com ele mais do que qualquer outra sessão."
- < 72%: "Você não se parece com ele. Também não se parece com você."

**Evento:** `C5_S7_DIALOGUE_END` → terminal liberado; controle total ao jogador (pode andar, rever o diário, ir à sala de manutenção).

---

### Cena 8 — A decisão
**Estado:** `C5_S8`

O jogador interage com o terminal do núcleo. Opções conforme `EndingManager` (ver `ENDINGS.md`). A escolha pede confirmação ("Esta decisão é definitiva. Confirmar?") e grava um checkpoint **antes** da confirmação (`C5_CP_DECISION`), para que o jogador possa ver os outros finais depois.

**Evento:** `C5_S8_ENDING_SELECTED` → epílogo correspondente → créditos.

---

## 4. Evidências e documentos

| ID | Obrigatório | Uso |
|---|---|---|
| `DOC_C5_INCIDENT_1..4` | Sim | Puzzle 1 |
| `DOC_C5_EMERGENCY_AUDIO` | Sim (automático) | Contexto |
| `EV_DANIEL_ORIGINAL` | Sim | Final C (instância DR-020) |
| `DOC_HENRIQUE_EXPORT_3` | Não | Nota 3/3 (na sala de servidores) |

## 5. Persistência nova
`c5_state`, `export_prepared`, `ending_selected`, `scare_c5_*_done`, `endings_seen` (global, fora do save da partida, para menu de extras).

## 6. Critérios de aceite
- [ ] O subsolo só abre com `subsolo_unlocked`.
- [ ] Puzzle 1 dedutível pelo conteúdo dos documentos.
- [ ] Puzzle 2: cada sala falsa coincide com exatamente dois sensores; a B com três; erro leva à sala de simulação e volta.
- [ ] O arquivo original mostra "INSTÂNCIA ATIVA: DR-020".
- [ ] A sala de manutenção abre com 006 e só depois de `C5_S5_ORIGINAL_VIEWED`.
- [ ] O painel informa o campo errado e aceita novas tentativas.
- [ ] Finais A e B sempre aparecem; C só com as condições do `ENDINGS.md`.
- [ ] Checkpoint antes da confirmação final funciona.
- [ ] Nenhum combate, chefe ou morte.
