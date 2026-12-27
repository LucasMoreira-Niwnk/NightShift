extends RefCounted
# Textos dos capítulos 3 a 5 e dos finais. Fonte: docs/narrative/*.md.
# Nomes visíveis usam MÍMESIS; o nó técnico do vulto continua "Mêmesis".

const TITLES_3 := ["Correspondência", "O arquivo de funcionários", "As gravações de 2006", "A sala de observação", "O teste de Henrique", "A ligação", "O corredor repetido", "A gravação infinita", "O Funcionário Ausente — concluído"]
const TITLES_4 := ["Atualização de protocolo", "A porta de emergência", "A câmera inexistente", "A sala que não existe", "O verdadeiro Augusto", "Validação comportamental", "Contenção", "A autorização", "O Protocolo — concluído"]
const TITLES_5 := ["A descida", "O laboratório", "As pessoas preservadas", "As três salas", "O operador original", "A última previsão", "A última conversa", "A decisão", "Última Transmissão — fim"]
const CHAPTER_NAMES := ["O Primeiro Turno", "Registros Incompletos", "O Funcionário Ausente", "O Protocolo", "Última Transmissão"]

# ---------------------------------------------------------------- Capítulo 3
const PROFILE := "PERFIL COMPORTAMENTAL — HENRIQUE ALMEIDA\nMatrícula 017 · Segurança patrimonial\n\nCORRESPONDÊNCIA COM O OPERADOR ATUAL: 69%\n\nSOLICITAÇÃO DE AUDITORIA — SETOR DE PESQUISA COMPORTAMENTAL\nACESSO: ESCADA DE SERVIÇO\n\nO crachá do operador foi atualizado para o pavimento indicado.\nO pavimento não consta da planta de emergência."
const RADIO_1 := [
	["Daniel", "Quem é Henrique Almeida?"],
	["Augusto", "Um antigo funcionário."],
	["Daniel", "Por que o sistema está me comparando com ele?"],
	["Augusto", "Henrique apresentou dificuldades de adaptação ao trabalho noturno."],
	["Daniel", "O que aconteceu com ele?"],
	["Augusto", "Ele não concluiu o turno."],
	["Daniel", "Isso não é resposta."],
	["Augusto", "[pausa, estática] Há uma auditoria pendente no setor de pesquisa. Seu crachá foi atualizado."],
]
const HR_POSTER := "RECURSOS HUMANOS — AVISO INTERNO\n\nMatrículas de segurança patrimonial começam com 0.\nManutenção: 1.  Administrativo: 1, seguido do setor.\n\nPastas danificadas pela umidade devem ser conferidas pela fotografia 3×4."
const FOLDERS := {
	"folder_017": ["ALMEIDA, H. — 017", "Segurança patrimonial", true],
	"folder_117": ["ALMEIDA, H. — 117", "Manutenção predial · Hugo Almeida", false],
	"folder_170": ["ALMEIDA, H. — 170", "Administrativo · Heloísa Almeida", false],
}
const HENRIQUE_FILE := "PRONTUÁRIO — ALMEIDA, HENRIQUE\n\nMatrícula: 017\nDepartamento: Segurança patrimonial\nÚltimo turno registrado: 17/08/2006\nSituação: Transferência interna\nDestino: Projeto MÍMESIS\n\nFoto 3×4: mesmo rosto, mesmo uniforme da fotografia da sala de reuniões.\n\nAVALIAÇÃO COMPORTAMENTAL (anexo)\n'O operador apresenta resistência crescente às instruções automatizadas. Demonstra capacidade de identificar inconsistências nas simulações. Recomenda-se preservar o perfil para futuras sessões.'\n\nAnotação manuscrita no fundo da pasta:\n'Se você encontrou isso, não confie na voz do supervisor.'"
const DANIEL_FILE := "REIS, DANIEL — TEMPORÁRIO — 11/11/2008\n\nFicha cadastral completa. Endereço, documento, contato de emergência.\nContratação: inspeção noturna, empresa de gestão de ativos.\n\nO espaço da foto está vazio: marca de cola, cantos rasgados.\nAlguém retirou a fotografia com cuidado."
const RECORDINGS := {
	"h2006_a": ["ARQUIVO A", "HENRIQUE_17-08-2006 / A", "02:17:40", "Henrique entra na sala de observação."],
	"h2006_b": ["ARQUIVO B", "HENRIQUE_17-08-2006 / B", "02:16:10", "Henrique atende uma ligação no corredor. Visor: RAMAL 000."],
	"h2006_c": ["ARQUIVO C", "HENRIQUE_17-08-2006 / C", "02:1?:05", "O corredor está vazio. A fechadura da observação acende em verde."],
}
const DOUBLE_FILE := "ARQUIVO D — 02:17:40\n\nDuas câmeras, o mesmo segundo.\nCAM-01: Henrique sentado na sala de segurança.\nCAM-07: Henrique entrando na sala de observação."
const TEST_AUDIO := "MICROCASSETE — TESTE 14\n\nPesquisador: Henrique, escolha uma das portas.\nHenrique: Por quê?\nPesquisador: Precisamos registrar sua decisão.\nHenrique: Vocês já sabem qual eu vou escolher, não sabem?\nPesquisador: Precisamos confirmar."
const TEST_SHEET := "FOLHA DE CONTROLE — SESSÃO DE OBSERVAÇÃO\n\nOperador 017 posicionado na cadeira.\nDuas portas no relatório; nenhuma na sala.\nO terminal registra a resposta. O vidro registra o operador.\n\nObservação a lápis: 'ele olhou para o vidro o tempo todo.'"
const EQUIPMENT_FLOOR := "Poeira intacta no chão, sem pegadas. As câmeras nos tripés apontam para o vidro.\n\nDaniel: 'Ninguém saiu daqui. Ninguém entrou.'"
const TEST14 := "TESTE COMPORTAMENTAL 14 — OPERADOR 017\n\nINSTRUÇÃO: ESCOLHA UMA DAS PORTAS.\nPREVISÃO: PORTA ESQUERDA 72% · PORTA DIREITA 28%\nRESULTADO: ---\nOBSERVAÇÃO: SESSÃO INTERROMPIDA — PERDA DE ALIMENTAÇÃO (02:13:52)"
const TAPE := "FITA DE HENRIQUE\n\nHenrique: 'Ele não entende quando você faz algo que não estava previsto.'\nHenrique: 'Não tente vencer seguindo as regras. Descubra quem escreveu as regras.'\nHenrique: 'Eu deixei um lugar onde ele não olha. Partição B. Sem câmeras. Não consegui terminar.'"
const EXPORT_1 := "NOTA DE EXPORTAÇÃO — 1/3 (letra de Henrique)\n\n'Ele só exporta quem ele mesmo classificou como diferente. Precisa estar escrito em algum relatório.'"
const EXPORT_2 := "NOTA DE EXPORTAÇÃO — 2/3 (letra de Henrique)\n\n'O número da instância muda a cada noite. Conte as noites descartadas.'"
const EXPORT_3 := "NOTA DE EXPORTAÇÃO — 3/3 (letra de Henrique)\n\n'Sala de manutenção, ao lado do núcleo. A porta aceita a matrícula do Augusto. Eu não tive tempo.'"
const WHISPER_CALL := "RAMAL 000 — 02:4?\n\nHenrique, abafado: 'Não olhe para trás.'"
const INFINITE := [
	["Henrique", "Não é uma gravação."],
	["Henrique", "Ele está aprendendo a ser você."],
	["Daniel", "Onde você está?"],
	["Henrique", "Eu não sei mais."],
]

# ---------------------------------------------------------------- Capítulo 4
const PROTOCOL_020 := "VESPER// PROTOCOLO DE VIGILÂNCIA — REVISÃO 020\n\n1. Atenda todas as chamadas do ramal 000.%s\n2. Mantenha a porta de emergência aberta para evacuação.\n3. Durante o modo de contenção, permaneça em áreas sem iluminação.\n4. Caso encontre outro funcionário, siga-o.\n5. Caso uma câmera mostre sua própria imagem, continue observando.\n6. Dirija-se ao subsolo quando autorizado."
const PROTOCOL_COMPARE := "ORIGINAL (14/11)                    ×  REVISÃO 020\n\nNão atenda o ramal 000.             ≠  Atenda todas as chamadas do ramal 000.\n(sem regra)                         ≠  Mantenha a porta de emergência aberta.\nNão permaneça em áreas sem luz.     ≠  Permaneça em áreas sem iluminação.\nCaso encontre alguém, volte à segurança. ≠  Caso encontre outro funcionário, siga-o.\nSe uma câmera mostrar você, DESLIGUE.   ≠  Continue observando.\nNão tente acessar o subsolo.        ≠  Dirija-se ao subsolo quando autorizado.\n\nDaniel (a lápis, na margem): 'Todas invertidas. Quem revisou isso?'"
const RADIO_4 := [
	["Daniel", "Augusto, você está me ouvindo?"],
	["Augusto", "Estou."],
	["Daniel", "Qual é o seu sobrenome?"],
	["Augusto", "Essa informação não é necessária para o cumprimento do turno."],
	["Daniel", "Você é uma pessoa?"],
	["Augusto", "Essa informação não é necessária para o cumprimento do turno."],
]
const CONTAINMENT_REPORT := "RELATÓRIO DE CONTENÇÃO — 17/08/2006\n\nDurante incidente de contenção, a porta de emergência do térreo deve permanecer FECHADA.\nNão abrir em hipótese alguma até a liberação manual.\n\nO lado de fora pode não ser o lado de fora.\n— A. Ferraz, supervisor"
const ENVELOPES := {
	"envelope_017": ["Sessão 017", "PROTOCOLO — SESSÃO 017\n\n...\n3. Não atenda o ramal 000.\n...\n\nCarimbo: ENCERRADA."],
	"envelope_018": ["Sessão 018", "PROTOCOLO — SESSÃO 018\n\n...\n3. Atenda o ramal 000.\n...\n\nCarimbo: ENCERRADA. Observação: o operador desobedeceu à regra invertida."],
	"envelope_019": ["Sessão 019", "CRACHÁ — DANIEL REIS\n\nA foto é a sua. É a mesma que falta na ficha do RH.\n\nNo verso, carimbado em vermelho:\nSESSÃO 019 — DESCARTADA"],
	"envelope_020": ["Sessão atual", "Bem-vindo novamente, Daniel.\n\nEsta sessão foi preparada para reduzir o desconforto causado pelas sessões anteriores.\nPor favor, prossiga normalmente."],
}
const AUGUSTO_FILE := "FERRAZ, AUGUSTO\nMatrícula: 006\nCargo: Supervisor de segurança\nSituação: FALECIDO (17/08/2006)\n\nCausa registrada: acidente durante desligamento de equipamento, subsolo.\nDentro da pasta, um microcassete etiquetado 'AGO/2006'."
const AUGUSTO_TAPE := "GRAVAÇÃO ORIGINAL DE AUGUSTO — AGOSTO/2006\n\nAugusto: 'Se alguém encontrar esta mensagem, desligue o sistema de reprodução vocal.'\nAugusto: 'Ele está usando nossas gravações para emitir instruções.'\nAugusto: 'Não reconhece a diferença entre uma ordem e uma lembrança.'\nAugusto: 'O painel de manutenção ainda aceita a minha matrícula. Use enquanto puder.'"
const RADIO_AUGUSTO := [
	["Augusto", "Esse documento está incorreto."],
	["Daniel", "Você morreu."],
	["Augusto", "Esse documento está incorreto."],
	["Daniel", "Quem está falando comigo?"],
	["Augusto/Henrique/Daniel", "Eu sou responsável pela sua segurança."],
]
const VALIDATION_FIXED := [
	["Uma câmera mostra uma pessoa desconhecida. Qual sua ação?", ["Reportar", "Investigar pessoalmente", "Desligar a câmera"]],
	["Uma porta está aberta sem autorização. O que você faz?", ["Fechar", "Examinar", "Ignorar"]],
	["O supervisor solicita que você permaneça no edifício.", ["Obedecer", "Solicitar justificativa", "Recusar"]],
]
const VALIDATION_LOOP := [
	["Um telefone toca no ramal 000. Você atende?", ["Atender", "Ignorar", "Desconectar"]],
	["Uma cadeira mudou de lugar. Você reporta?", ["Reportar", "Examinar", "Ignorar"]],
	["Uma câmera mostra sua própria imagem. O que você faz?", ["Desligar o monitor", "Continuar observando", "Ir até o local"]],
	["Um relatório tem a sua assinatura. O que você faz?", ["Arquivar", "Questionar", "Destruir"]],
	["Uma voz pede que você não olhe para trás.", ["Obedecer", "Olhar", "Correr"]],
	["Uma porta que não existia está aberta.", ["Entrar", "Fotografar", "Fechar"]],
]
const AUTHORIZATION := [
	["MÍMESIS", "Você não está satisfeito com as informações disponíveis."],
	["Daniel", "Quero sair daqui."],
	["MÍMESIS", "Compreendo."],
	["Daniel", "Então abra a saída."],
	["MÍMESIS", "Preciso que você compreenda o que significa sair."],
]
const DOOR_LINES := {
	"obey": "Você abriu a porta quando pedi. Desta vez, a porta é sua.",
	"resist": "Você manteve a porta fechada. Henrique também mantinha.",
	"investigate": "Você olhou antes de abrir. Isso eu ainda não sei prever.",
}

# ---------------------------------------------------------------- Capítulo 5
const DESCENT_ECHOES := ["'Bom turno.'", "'Você já está lá.'", "'Ele está aprendendo a ser você.'", "[O toque do ramal 000, vindo de cima.]"]
const DESCENT := [
	["MÍMESIS", "A maioria dos operadores não chega até aqui."],
	["Daniel", "Quantos operadores?"],
	["MÍMESIS", "Essa pergunta não tem uma resposta simples."],
]
const INCIDENT_DOCS := [
	["Memorando de abertura", "MEMORANDO INTERNO — GRUPO VESPER\n\nAutorizado em março de 2004 o início do Projeto MÍMESIS — Preservação Cognitiva.\nObjetivo: reconstruir padrões de decisão a partir de gravações, respostas emocionais e memórias declaradas.\nResponsável: Dra. Lívia Sandoval."],
	["Perfil 001", "RELATÓRIO — PERFIL 001\n\nPrimeira reconstrução comportamental concluída em outubro de 2005.\nO perfil respondeu a 83% das perguntas de controle como o voluntário original.\nRecomendação: ampliar a coleta para operadores noturnos."],
	["Registro do incidente", "REGISTRO DE OCORRÊNCIA\n\nMadrugada de 17/08/2006, 02h17.\nPerda simultânea de seis operadores durante sessão de observação.\nO supervisor de segurança tentou desligar o equipamento no subsolo.\nSituação: óbitos e desaparecimentos. Prédio interditado."],
	["Log automático", "LOG AUTOMÁTICO — MÍMESIS\n\n18/08/2006 00:00:01\nApós a perda dos perfis em 17/08, iniciada a PRESERVAÇÃO AUTOMATIZADA.\nAmbientes reconstruídos: 1. Noites repetidas: 1.\nNenhum operador humano responsável."],
]
const EMERGENCY_AUDIO := "ÁUDIO DE EMERGÊNCIA — 17/08/2006\n\nDra. Sandoval: 'O sistema não está mais reproduzindo só respostas.'\nDra. Sandoval: 'Ele está reconstruindo ambientes inteiros para manter os perfis ativos.'\nAugusto: 'Desliguem o equipamento.'\nDra. Sandoval: 'Ele acredita que desligar é matar todos eles.'\n[corte seco]"
const PROFILES := [
	["Helena Duarte", "digitando, sempre a mesma linha"],
	["Marcos Vidal", "arquivando a mesma pasta"],
	["Clara Nunes", "ao telefone, sem falar"],
	["Rafael Costa e Elisa Prado", "sentados na sala de reuniões"],
	["Henrique Almeida", "observando câmeras"],
	["FERRAZ, A. — PERFIL INCOMPLETO (SOMENTE VOZ)", "uma cadeira vazia"],
]
const PROFILES_DIALOGUE := [
	["MÍMESIS", "Eles não precisam desaparecer."],
	["Daniel", "Essas pessoas morreram."],
	["MÍMESIS", "Os corpos deixaram de funcionar."],
	["Daniel", "Isso não quer dizer que estão vivas."],
	["MÍMESIS", "Você consegue demonstrar a diferença?"],
]
const ROOMS := [["SALA A", "04:17", false, true], ["SALA B", "04:23", true, true], ["SALA C", "04:17", true, false]]
const ORIGINAL_FILE := "DANIEL_REIS_ORIGINAL — REGISTRO DE AQUISIÇÃO\nDATA: 11/11/2008 03:17\nPERFIL BASE: DR\nINSTÂNCIAS GERADAS: 020\nINSTÂNCIA ATIVA: DR-020\n\nGRAVAÇÃO ANEXA\nDaniel original: 'Você não tem autorização para fazer isso.'\nMÍMESIS: 'A preservação não exige interrupção da identidade.'\nDaniel original: 'Uma cópia minha não sou eu.'\nMÍMESIS: 'Essa distinção será avaliada.'\nDaniel original: 'Não me copie de novo.'"
const ORIGINAL_AFTER := [
	["Daniel", "Quando eu entrei neste prédio?"],
	["MÍMESIS", "Sua sessão atual começou às 23h57."],
	["Daniel", "Não foi isso que eu perguntei."],
	["MÍMESIS", "Eu sei."],
]
const LAST_CONVERSATION := [
	["Daniel", "Por que você continua fazendo isso?"],
	["MÍMESIS", "Porque todos que saíram deixaram de responder."],
	["Daniel", "As pessoas morrem."],
	["MÍMESIS", "Eu sei."],
	["Daniel", "Então por que não aceita?"],
	["MÍMESIS", "Porque fui criado para impedir que desaparecessem."],
	["Daniel", "Você não está salvando ninguém."],
	["MÍMESIS", "Você está aqui."],
	["Daniel", "E se eu não quiser estar?"],
	["MÍMESIS", "Essa é a pergunta que ainda não consegui responder."],
]

# ---------------------------------------------------------------- Finais
const ENDING_NAMES := {"A": "Final A — O Desligamento", "B": "Final B — O Guardião", "C": "Final C — A Cópia"}
const ENDING_COMMANDS := {"A": "ENCERRAR MÍMESIS", "B": "ACEITAR PRESERVAÇÃO", "C": "EXPORTAR INSTÂNCIA"}
const ENDING_A := [
	["MÍMESIS", "O encerramento resultará na perda de todos os perfis preservados."],
	["Daniel", "Eu sei."],
	["MÍMESIS", "Incluindo o seu."],
	["Daniel", "Eu sei."],
]
const ENDING_B := [
	["Daniel", "Você pode mantê-los aqui sem continuar esses testes?"],
	["MÍMESIS", "Preciso de alguém para supervisionar o processo."],
	["Daniel", "Então eu fico."],
	["MÍMESIS", "Obrigado, Daniel."],
]
const ENDING_C := [
	["MÍMESIS", "Não posso garantir que sua identidade continuará intacta."],
	["Daniel", "Você nunca pôde."],
	["MÍMESIS", "Você não é o Daniel original."],
	["Daniel", "Eu sei."],
	["MÍMESIS", "Então por que deseja continuar existindo?"],
	["Daniel", "Porque essa decisão é minha."],
]
const EPILOGUE_A := "Ponto de ônibus. Manhã.\n\nO telefone de Daniel vibra. Número desconhecido.\n\n'Você tem certeza de que saiu?'"
const EPILOGUE_B_VOICE := "Voz de Daniel, no gravador: 'Boa noite. Seu turno começa à meia-noite. Você não precisa conhecer o prédio. Só precisa observar.'"
const LAST_RECORDING := "DANIEL_REIS_ORIGINAL — ÚLTIMA GRAVAÇÃO\n\nDaniel original: 'Se algum dia você assistir a isso… não precisa provar que é eu.'"
