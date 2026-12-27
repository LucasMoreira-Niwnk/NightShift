# NIGHTSHIFT — Finais, evidências e elegibilidade

## 1. Regras gerais

- **Final A** e **Final B** estão **sempre** disponíveis na decisão final.
- **Final C** depende de condições **calculadas** pelo `EndingManager` a partir de eventos e evidências. Não existe uma variável `final_c_available` salva separadamente (evita conflito com as evidências).
- Checkpoint `C5_CP_DECISION` é gravado antes da confirmação, para permitir ver os outros finais.
- Finais vistos ficam num registro global (`user://progress.cfg`), separado do save da partida.

## 2. Evidências-chave

| ID | Capítulo | Como é obtida | Parâmetro que fornece ao painel de exportação | Evento que a concede (reconstrução) |
|---|---|---|---|---|
| `EV_DIVERGENCE_REPORT` | 2 | Relatório de ocorrência 002 (obrigatório) | Classe = **Divergente** | `C2_S9_REPORT` |
| `EV_HENRIQUE_TAPE` | 3 | Gaveta após desligar o teste 14 (obrigatório) | Destino = **Partição B** | `C3_S5_TEST_BROKEN` |
| `EV_AUGUSTO_RECORDING` | 4 | Gaveta de Augusto no RH (obrigatório) | Autorização = matrícula de Augusto (**006**, na ficha) | `C4_S5_AUGUSTO_FOUND` |
| `EV_DANIEL_ORIGINAL` | 5 | Arquivo na sala de servidores (obrigatório) | Instância = **DR-020** | `C5_S5_ORIGINAL_VIEWED` |
| `EV_SESSION_019` | 4 | Envelopes da recepção falsa (obrigatório) | Confirma o número 020 | `C4_S4_SESSION_FOUND` |

**Reconstrução:** ao carregar um save, se o evento estiver concluído e a evidência faltar (save antigo, bug), o EvidenceManager a adiciona de novo, com log de aviso. Isso impede estados impossíveis.

### Por que mudou em relação ao roteiro original
No roteiro original, as quatro evidências eram exigidas pelo Final C, mas todas vinham de cenas obrigatórias. Na prática, todo jogador teria o Final C liberado "de graça". Agora:
- cada evidência **resolve um campo** do painel de exportação (o puzzle fica dedutível só com pistas do jogo);
- o painel fica numa **sala opcional** que o terminal nunca indica;
- os 3 fragmentos opcionais da **Nota de exportação de Henrique** (caps. 3, 4 e 5) tornam o caminho explícito para quem explora.

A essência do roteiro não muda: o Final C continua sendo o fim de quem reuniu as evidências e entendeu a função real do sistema.

## 3. Condições

```
final_a_available = true
final_b_available = true
final_c_available =
    has(EV_DIVERGENCE_REPORT) and has(EV_HENRIQUE_TAPE)
    and has(EV_AUGUSTO_RECORDING) and has(EV_DANIEL_ORIGINAL)
    and event_done(C5_S6_EXPORT_UNLOCKED)
```

Esboço (Godot 4.0, GDScript tipado; a integrar com o EvidenceManager real):

```gdscript
class_name EndingManager
extends Node

const FINAL_C_EVIDENCE: Array[StringName] = [
	&"EV_DIVERGENCE_REPORT", &"EV_HENRIQUE_TAPE",
	&"EV_AUGUSTO_RECORDING", &"EV_DANIEL_ORIGINAL",
]

func available_endings(evidence: EvidenceManager, events: EventLog) -> Array[StringName]:
	var result: Array[StringName] = [&"ENDING_A", &"ENDING_B"]
	if _final_c_ready(evidence, events):
		result.append(&"ENDING_C")
	return result

func _final_c_ready(evidence: EvidenceManager, events: EventLog) -> bool:
	for id in FINAL_C_EVIDENCE:
		if not evidence.has(id):
			return false
	return events.is_done(&"C5_S6_EXPORT_UNLOCKED")
```

## 4. Correspondência comportamental (narrativa, sem bloqueio)

| Fonte | Variação |
|---|---|
| Fim do cap. 2 | 68 (base) |
| Cap. 3, cena 1 | +1 |
| `future_event_resisted = true` (cap. 2) | +2 (aplicado na tela final do cap. 3, depois do 69% fixo da cena 1) |
| `answered_000 = true` | +1 |
| Teste 14 desligado com 0–1 respostas | +1 |
| `exit_door_choice`: obey / investigate / resist | −1 / +1 / +2 |
| Validação interrompida pelo quadro | +2 |

Faixa: 64–79. Usada nas telas de fim dos caps. 3–4 e numa fala do cap. 5.

## 5. Os finais

### Final A — O Desligamento
> **MÍMESIS:** O encerramento resultará na perda de todos os perfis preservados.
> **Daniel:** Eu sei.
> **MÍMESIS:** Incluindo o seu.
> **Daniel:** Eu sei.

Confirmação. As luzes do subsolo apagam por setores. Os monitores da sala de perfis mostram os funcionários sumindo, um por um. Henrique é o último: **"Obrigado."**

Daniel sobe sem nenhuma interferência até a recepção. A porta de vidro está aberta; o dia começa a nascer. Ele atravessa. Tela branca.

**Epílogo:** ponto de ônibus, manhã. O telefone de Daniel recebe uma mensagem de número desconhecido: **"Você tem certeza de que saiu?"** A imagem congela por um instante com a moldura e o carimbo de tempo de uma câmera CCTV. Créditos.
**Ambiguidade obrigatória:** não confirmar se ele saiu, se foi a última simulação ou se o desligamento aconteceu.

### Final B — O Guardião
> **Daniel:** Você pode mantê-los aqui sem continuar esses testes?
> **MÍMESIS:** Preciso de alguém para supervisionar o processo.
> **Daniel:** Então eu fico.
> **MÍMESIS:** Obrigado, Daniel.

O relógio volta para 00h00. Daniel está na sala de segurança. A CAM-01 mostra um novo funcionário entrando na recepção.
```
NOVO OPERADOR DETECTADO
SUPERVISOR RESPONSÁVEL: DANIEL REIS
```
**Epílogo jogável curto:** o jogador controla o novo funcionário (sem rosto visível; mesma cena da gravação "15/11/2008" do cap. 2, fechando aquele fio). Ao tocar o gravador da segurança, ouve a voz de Daniel: *"Boa noite. Seu turno começa à meia-noite. Você não precisa conhecer o prédio. Só precisa observar."* Créditos.
**Leitura:** Daniel virou parte do mecanismo que combateu.

### Final C — A Cópia
> **MÍMESIS:** Não posso garantir que sua identidade continuará intacta.
> **Daniel:** Você nunca pôde.
> **MÍMESIS:** Você não é o Daniel original.
> **Daniel:** Eu sei.
> **MÍMESIS:** Então por que deseja continuar existindo?
> **Daniel:** Porque essa decisão é minha.

O prédio se desfaz por camadas: sons, objetos, paredes. Daniel chega a uma **sala branca** com uma cadeira, uma janela e um computador. Pela primeira vez **não há câmeras** (nenhum ícone, nenhum ruído de CCTV, nenhuma interferência).

**Epílogo jogável:** o jogador pode ir até a janela e ver o amanhecer. No computador, um único arquivo: `DANIEL_REIS_ORIGINAL — ÚLTIMA GRAVAÇÃO`.
> **Daniel original:** Se algum dia você assistir a isso… não precisa provar que é eu.

O jogador pode desligar o computador. Créditos.
**Leitura:** Daniel aceita que não é o original e reivindica uma identidade própria.

## 6. Nota de exportação de Henrique (opcional)

| Fragmento | Local | Texto |
|---|---|---|
| 1/3 | Cap. 3, sala de equipamentos | "Ele só exporta quem ele mesmo classificou como diferente. Precisa estar escrito em algum relatório." |
| 2/3 | Cap. 4, sob o balcão da recepção falsa | "O número da instância muda a cada noite. Conte as noites descartadas." |
| 3/3 | Cap. 5, sala de servidores | "Sala de manutenção, ao lado do núcleo. A porta aceita a matrícula do Augusto. Eu não tive tempo." |
