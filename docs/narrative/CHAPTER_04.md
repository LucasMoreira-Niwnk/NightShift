# Capítulo 4 — O Protocolo

**Horário narrativo:** 03h00–04h00 · **Duração-alvo:** 35–45 min (a medir) · **Cenas:** 8 · **Puzzles:** 3 · **Sustos principais:** 3
**Intensidade predominante:** desconfiança e tensão
**Mecânica nova:** instruções do terminal que podem ser falsas + decisões com consequência perceptível + câmera simulada (CAM-00)

**Intenção:** o jogador para de obedecer por reflexo. A pergunta do capítulo: *seguir as instruções é a maneira de sobreviver?*

---

## 0. Regra de interface deste capítulo (obrigatória)

- Mensagens do terminal passam a ter o prefixo **`VESPER//`** e cor âmbar. São a voz do prédio e podem mentir.
- O **tablet** (Tab/M) continua com as anotações de Daniel e é sempre verdadeiro. Quando o terminal pede algo perigoso, o tablet registra a dúvida ("O terminal quer a porta aberta. O relatório diz o contrário.") e nunca manda obedecer.
- Pausa, configurações, controles, legendas, acessibilidade e "Sair do jogo" **nunca** são afetados pela ficção.

## 0.1 Estado de entrada
- `C3_S8_FINAL_RECORDING` concluído; checkpoint `C4_CP0` na sala de segurança, 03h00.
- Flags herdadas: `future_event_resisted`, `answered_000`, `c3_test_answers`, `behavior.correspondence`.

## 1. Linha do tempo

| Min | Cena | Título | Local | Intensidade |
|---|---|---|---|---|
| 00–04 | 1 | Atualização de protocolo | Segurança | 3/5 |
| 04–09 | 2 | A porta de emergência | Corredor principal (térreo) | 3/5 |
| 09–15 | 3 | A câmera inexistente | Segurança | 4/5 |
| 15–20 | 4 | A sala que não existe | 3º andar → recepção falsa | 4/5 |
| 20–25 | 5 | O verdadeiro Augusto | RH + Arquivo Histórico | 3/5 |
| 25–31 | 6 | Validação comportamental | RH / corredor de pesquisa | 4/5 |
| 31–36 | 7 | Contenção | 3º andar → escada de serviço → segurança | 5/5 |
| 36–40 | 8 | A autorização | Segurança | 3/5 |

---

## 2. Roteiro cena por cena

### Cena 1 — Atualização de protocolo
**Estado:** `C4_S1`

O terminal força uma tela: `VESPER// ATUALIZAÇÃO OBRIGATÓRIA DE PROTOCOLO — REVISÃO 020`.

**Protocolo de Vigilância — Revisão 020** (`DOC_C4_PROTOCOL_020`)
1. Atenda todas as chamadas do ramal 000.
2. Mantenha a porta de emergência aberta para evacuação.
3. Durante o modo de contenção, permaneça em áreas sem iluminação.
4. Caso encontre outro funcionário, siga-o.
5. Caso uma câmera mostre sua própria imagem, continue observando.
6. Dirija-se ao subsolo quando autorizado.

O diário abre os dois protocolos **lado a lado** (original do cap. 1 × revisão 020). Cada regra contraditória fica sublinhada.
Se `answered_000 = true`, a regra 1 tem um acréscimo: *"O operador já demonstrou conformidade."*

> **Daniel:** Augusto, você está me ouvindo?
> **Augusto:** Estou.
> **Daniel:** Qual é o seu sobrenome?
> **Augusto:** Essa informação não é necessária para o cumprimento do turno.
> **Daniel:** Você é uma pessoa?
> **Augusto:** Essa informação não é necessária para o cumprimento do turno.

**Detalhe:** "Revisão 020" é a primeira aparição do número da sessão atual. Só vai fazer sentido na cena 4.

**Eventos:** `C4_S1_PROTOCOL` (ler o documento) · `C4_S1_COMPARE` (abrir comparação; opcional).

---

### Cena 2 — A porta de emergência
**Estado:** `C4_S2` · **Checkpoint:** `C4_CP1`

`VESPER// ABRA A PORTA DE EMERGÊNCIA DO TÉRREO. EVACUAÇÃO PREVENTIVA.`

O **Relatório de Contenção — 17/08/2006** (`DOC_C4_CONTAINMENT_REPORT`) aparece impresso na bandeja da impressora (ou já está no Arquivo do térreo, se o jogador explorou): *"Durante incidente de contenção, a porta de emergência do térreo deve permanecer fechada. Não abrir em hipótese alguma até a liberação manual."*

**Puzzle 1 — Protocolos contraditórios**
- **Ferramentas:** CAM-02 (enquadra a porta e seu visor de vidro), zoom, o relatório e a própria porta.
- **Observação-chave:** com zoom na CAM-02, o visor de vidro da porta mostra **luz fluorescente** do outro lado, e não a chuva e a escuridão do estacionamento. O lado de fora não é o lado de fora.

| Decisão (`exit_door_choice`) | Como é detectada | Consequência imediata | BehaviorTracker |
|---|---|---|---|
| `obey` | Abrir a porta sem ter feito zoom na CAM-02 nem lido o relatório | Atrás da porta há **outro corredor principal**. Andando por ele, o jogador volta ao mesmo corredor pelo lado oposto. `VESPER// OBEDIÊNCIA REGISTRADA.` | −1 |
| `resist` | Interagir com "Manter fechada" (trava a barra antipânico) ou voltar ao terminal e responder "Recusar" | A CAM-02 mostra, pelo visor, **Daniel do lado de fora**, na chuva, batendo no vidro sem som. Some ao trocar de câmera. `VESPER// RESISTÊNCIA REGISTRADA.` | +2 |
| `investigate` | Fazer zoom no visor pela CAM-02 **e** ler o relatório antes de agir (depois pode abrir ou manter fechada) | Daniel comenta: "Isso não é a rua." Se abrir: mesmo corredor do `obey`, mas com uma anotação de Henrique na parede ("Você olhou antes. Bom."). `VESPER// COMPORTAMENTO INVESTIGATIVO REGISTRADO.` | +1 |

- Todas as escolhas avançam. Não existe resposta "errada".
- **Fallback:** se o jogador não fizer nada por 3 min, o tablet sugere "Talvez dê para ver a porta pela CAM-02 antes."

**Evento:** `C4_S2_EXIT_DECISION` (única; persistir `exit_door_choice`).

---

### Cena 3 — A câmera inexistente
**Estado:** `C4_S3`

Nova entrada na lista do CCTV: **`CAM-00 — LOCALIZAÇÃO DESCONHECIDA`**. Mostra uma sala sem janelas, que não consta na planta, com uma cadeira igual à da Sala de Observação no centro.

**Puzzle 2 — O que a CAM-00 está filmando?**
- **Objetivo (tablet):** "A sala reage a mim? Testar."
- **Três ações controladas**, feitas com a CAM-00 selecionada (o monitor físico mostra o mesmo SubViewport, então dá para agir e olhar ao mesmo tempo):
  1. Acender/apagar a **lanterna** → a luz da sala desconhecida acende/apaga junto.
  2. Abrir/fechar a **porta da segurança** → uma porta fora do quadro range na CAM-00 com o mesmo som.
  3. Ligar/desligar a **luminária de mesa** do terminal → a lâmpada da sala desconhecida acompanha.
- O tablet marca cada teste conforme acontece (1/3, 2/3, 3/3).
- **Conclusão (Daniel):** "Não é uma sala. É… eu. É o que ele acha que eu estou fazendo."
- **Susto principal 1** (`C4_S3_CAM00_FIGURE`): depois do 3º teste, uma figura aparece na cadeira da CAM-00, olhando para a lente, e repete o último gesto do jogador (ex.: virar a cabeça). Dura enquanto o jogador olhar; ao desviar, a cadeira fica vazia.
- **Anti-softlock:** as três ações são repetíveis; a ordem não importa.

**Evento:** `C4_S3_CAM00_SOLVED`.

---

### Cena 4 — A sala que não existe
**Estado:** `C4_S4` · **Checkpoint:** `C4_CP2`

`VESPER// AUDITORIA PENDENTE — SETOR DE PESQUISA.` No corredor de pesquisa (3º andar) há **uma porta que não estava lá**, com placa "RECEPÇÃO".

Atrás dela: uma **reprodução exata da recepção** do início do jogo — balcão, relógio em 23h57, chuva na porta de vidro. (Instanciar uma cópia do módulo da recepção numa área isolada; sem exterior acessível.)

No balcão, quatro envelopes empilhados:

| Envelope | Conteúdo |
|---|---|
| Sessão 017 | Protocolo com a regra "Não atenda o ramal 000" |
| Sessão 018 | Mesmo protocolo, regra 3 trocada: "Atenda o ramal 000" |
| Sessão 019 | Crachá com **a foto de Daniel** (a mesma que falta na ficha do RH). No verso: **SESSÃO 019 — DESCARTADA** |
| Atual | "Bem-vindo novamente, Daniel. Esta sessão foi preparada para reduzir o desconforto causado pelas sessões anteriores. Por favor, prossiga normalmente." |

> **Daniel:** Dezenove… E essa aqui é a vinte.

- **Evidência-chave:** `EV_SESSION_019` (crachá descartado; mostra que esta é a sessão 020).
- **Opcional:** fragmento 2/3 da Nota de exportação de Henrique, colado sob o balcão.
- Ao sair, a porta volta a ser parede.

**Evento:** `C4_S4_SESSION_FOUND`.

---

### Cena 5 — O verdadeiro Augusto
**Estado:** `C4_S5`

O tablet sugere voltar ao RH: "Se há uma ficha minha, deve haver uma do Augusto."

No RH, uma gaveta antes emperrada agora abre: **FERRAZ, AUGUSTO — MATRÍCULA 006 — SUPERVISOR DE SEGURANÇA — SITUAÇÃO: FALECIDO (17/08/2006)**. Dentro, um microcassete.

**Gravação original de Augusto — agosto/2006** (`EV_AUGUSTO_RECORDING`, evidência-chave)
> **Augusto:** Se alguém encontrar esta mensagem, desligue o sistema de reprodução vocal.
> **Augusto:** Ele está usando nossas gravações para emitir instruções.
> **Augusto:** Não reconhece a diferença entre uma ordem e uma lembrança.
> **Augusto:** O painel de manutenção ainda aceita a minha matrícula. Use enquanto puder.

O rádio liga imediatamente.
> **Augusto:** Esse documento está incorreto.
> **Daniel:** Você morreu.
> **Augusto:** Esse documento está incorreto.
> **Daniel:** Quem está falando comigo?
> **Augusto:** Eu sou responsável pela sua segurança.

A voz começa a sobrepor Augusto, Henrique e Daniel.

**Ação obrigatória:** no Arquivo Histórico, o rack do DVR tem um módulo rotulado **"SÍNTESE VOCAL — SV-2"**. Puxar a alavanca de ejeção. A partir daqui, todas as falas do sistema usam a **voz própria de MÍMESIS** (sobreposição processada das três vozes) e o falante na legenda muda de "Augusto" para **"MÍMESIS"**.

**Eventos:** `C4_S5_AUGUSTO_FOUND` · `C4_S5_VOICE_CUT` · persistir `system_voice = "mimesis"`.

---

### Cena 6 — Validação comportamental
**Estado:** `C4_S6`

A porta da escada de serviço tranca. No terminal do RH:

```
MÍMESIS — BEHAVIORAL VALIDATION
Avaliação do operador. Responda de acordo com seu julgamento.
```

**Puzzle 3 — Romper o padrão**
- Cada pergunta mostra a **previsão do sistema** ao lado das opções, calculada pelas escolhas anteriores do jogador (consequência perceptível):

| # | Pergunta | Opções | Previsão vem de |
|---|---|---|---|
| 1 | Uma câmera mostra uma pessoa desconhecida. Qual sua ação? | Reportar · Investigar pessoalmente · Desligar a câmera | Comportamento nos caps. 1–2 (padrão: Reportar 61%) |
| 2 | Uma porta está aberta sem autorização. O que você faz? | Fechar · Examinar · Ignorar | `exit_door_choice` (obey→Ignorar, resist→Fechar, investigate→Examinar; 70–84%) |
| 3 | O supervisor solicita que você permaneça no edifício. | Obedecer · Solicitar justificativa · Recusar | `answered_000` e `future_event_resisted` |

- Qualquer resposta: `DENTRO DA MARGEM PREVISTA`. Depois da 3ª, o sistema gera mais perguntas, reciclando acontecimentos da noite ("Um telefone toca no ramal 000. Você atende?", "Uma cadeira mudou de lugar. Você reporta?"). Não termina.
- Se `c3_test_answers ≥ 2`: MÍMESIS comenta: "Você também respondeu ao teste 14 antes de entender."
- **Pistas:** fita de Henrique ("Descubra quem escreveu as regras"); o puzzle 3 do cap. 3 (interruptor); no corredor, o **quadro de manutenção do andar** com o disjuntor **"TERMINAIS — PESQUISA"**.
- **Solução:** desligar o disjuntor dos terminais no quadro físico do corredor.
- **Fallback:** 5ª pergunta → Daniel: "Isso não vai acabar. Henrique desligou o equipamento." 8ª pergunta → o quadro do corredor recebe destaque de interação.
- **Anti-softlock:** a escada só fica trancada durante a cena; o quadro fica no mesmo andar.

**Evento:** `C4_S6_VALIDATION_ABORTED` → contenção. BehaviorTracker: +2.

---

### Cena 7 — Contenção
**Estado:** `C4_S7` · **Checkpoint:** `C4_CP3` (início da contenção)

`MÍMESIS// MODO DE CONTENÇÃO.` Luzes principais apagam (as luminárias usam o mesmo apagão dos caps. 1–2). Só luzes de emergência vermelhas indicam a rota: corredor → escada de serviço → 2º andar → térreo → segurança. Algumas portas laterais trancam. As câmeras do terminal, se consultadas no caminho, mostram ambientes que não batem com os reais.

**Susto principal 2 — A aproximação** (`C4_S7_APPROACH`)
- Entidade com **posições predefinidas** (6–8 marcadores ao longo da rota) e regra de visibilidade: só muda de marcador quando está fora da tela **e** ocluída (raycast).
- Nunca ocupa um marcador a menos de 3 m da rota direta do jogador; nunca bloqueia porta ou escada.
- Se o jogador ficar parado 20 s, a entidade recua um marcador (não é armadilha).
- Sem contato, dano ou morte. Reaproveitar o vulto (FogVolume) existente.

**Susto principal 3 — O ocupante** (`C4_S7_OCCUPANT`)
- Ao entrar na segurança: alguém sentado na cadeira do operador, de costas. Vira a cabeça devagar. **É Daniel.**
- As luzes apagam por ~1 s; quando voltam, a cadeira está vazia e ainda gira.
- Única. Se o jogador recarregar `C4_CP3`, o ocupante só aparece se `scare_c4_occupant_done = false`.

**Evento:** `C4_S7_CONTAINMENT_END` (entrar na segurança) → luzes voltam.

---

### Cena 8 — A autorização
**Estado:** `C4_S8`

Pela primeira vez, o terminal fala sem prefixo, em texto limpo.

> **MÍMESIS:** Você não está satisfeito com as informações disponíveis.
> **Daniel:** Quero sair daqui.
> **MÍMESIS:** Compreendo.
> **Daniel:** Então abra a saída.
> **MÍMESIS:** Preciso que você compreenda o que significa sair.

Linha variável por `exit_door_choice`:
- `obey`: "Você abriu a porta quando pedi. Desta vez, a porta é sua."
- `resist`: "Você manteve a porta fechada. Henrique também mantinha."
- `investigate`: "Você olhou antes de abrir. Isso eu ainda não sei prever."

Terminal:
```
CORRESPONDÊNCIA: {valor}%
ACESSO AO SUBSOLO: AUTORIZADO
```
Som de fechadura no corredor do térreo: a porta do subsolo (trancada desde o cap. 1) se abre. Relógio: **04h00**.

**CAPÍTULO 4 CONCLUÍDO — O Protocolo — Próximo: Última Transmissão**

**Evento:** `C4_S8_CORE_ACCESS` → checkpoint `C5_CP0`.

---

## 3. Evidências e documentos

| ID | Obrigatório | Uso |
|---|---|---|
| `DOC_C4_PROTOCOL_020` | Sim | Comparação de protocolos |
| `DOC_C4_CONTAINMENT_REPORT` | Não (recomendado) | Puzzle 1 |
| `EV_SESSION_019` | Sim | Prova da sessão 020 |
| `EV_AUGUSTO_RECORDING` | Sim | Final C (autorização = matrícula 006) |
| `DOC_C4_AUGUSTO_FILE` | Sim | Matrícula 006 |
| `DOC_HENRIQUE_EXPORT_2` | Não | Nota de exportação 2/3 |

## 4. Persistência nova
`exit_door_choice`, `system_voice`, `c4_validation_questions_seen`, `scare_c4_*_done`, `subsolo_unlocked`.

## 5. Critérios de aceite
- [ ] Mensagens do terminal têm o prefixo `VESPER//` e nunca alteram menus, configurações ou o tablet.
- [ ] As três decisões da porta são detectáveis, persistem e geram efeitos visíveis na cena 2, no teste da cena 6 e na fala da cena 8.
- [ ] A CAM-00 responde às três ações, em qualquer ordem, também pelo monitor físico.
- [ ] A recepção falsa não tem saída para o exterior e não quebra o culling dos andares.
- [ ] Depois de `C4_S5_VOICE_CUT`, nenhuma legenda mostra "Augusto" como falante do sistema.
- [ ] O teste de validação só termina pelo quadro físico; fallbacks aparecem na 5ª e na 8ª pergunta.
- [ ] A entidade da contenção nunca bloqueia a rota e recua se o jogador parar.
- [ ] Carregar `C4_CP3` não repete sustos já vistos.
- [ ] A porta do subsolo abre e o capítulo termina às 04h00.
