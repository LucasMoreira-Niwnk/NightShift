---
name: mapa-vesper
description: Abre o mapa 3D do Edifício Vesper (NIGHTSHIFT) para a pessoa revisar e mover objetos, e depois coloca no jogo as posições que ela editou, no Godot 4.0 e no 4.7. Use quando pedirem para abrir ou atualizar o mapa, revisar objetos, mudar a posição de um objeto (extintor, placa, móvel, luminária), ou disserem "já editei", "coloca no jogo", "aplica o que mudei no mapa".
---

# Mapa do Vesper: editar na página, aplicar no jogo

Fale simples e curto, em português. Siga o `AGENTS.md`: a história não muda. Mova só o que a pessoa editou; o que você notar além disso, conte e pergunte.

A pasta 4.0 é a deste projeto. A 4.7 é a cópia ao lado, `../game lucas-godot47`; se não existir, trabalhe só no 4.0 e avise.

## Abrir para a pessoa editar

No app do Claude, use `preview_start` com o nome `mapa` (`.claude/launch.json`) e vá para `http://localhost:8765/#revisao`. Fora dele: `python tools/mapa_editar.py --abrir`.

Explique: clicar no objeto, **Editar posição**, arrastar, **Pronto**. Salva sozinho em `tools/mapa_edicoes.json`. O arquivo `docs/mapa/mapa.html` aberto direto **não** salva para você. No subsolo, o "Mapa novo" é aproximado; para ajuste fino, "Mapa atual".

## Aplicar no jogo

1. **Ler:** `python tools/mapa_editar.py --lista`. Mostra a peça, o centro antes e depois em coordenadas do jogo, quanto andou e girou. Lista vazia: diga isso e pare.
2. **Conferir o lugar antes de mover:** tem parede atrás? Tapa porta, janela, placa ou passagem? Peça de história (`o["s"]`, terminal, pista)? Se atrapalhar, mostre o problema e pergunte.
3. **Achar a peça** pelo caminho da lista e **somar o "andou"** na posição dela, convertido para os eixos do pai se ele estiver girado:
   - `Ambientacao/...` → `game/scenes/ambientacao.tscn`.
   - Outras do térreo, 2º andar e rua → `game/scenes/cenario_editavel.tscn`. Nomes se repetem: confirme pela posição atual. Preserve todo `metadata/vesper_*` e `exploration_*`.
   - `Abandono/Abandono_<sala>/...` ou `.../Abandono_<sala>/...` (mofo, reboco, papel, móvel que entrou para o prédio parecer abandonado) → `game/scripts/abandono/<sala>.gd`, em metros, no sistema da sala. Depois rode a suíte: `ABANDONO_TEST_OK` confere apoio, porta livre e passagem.
   - Subsolo (`basement.gd`, x ≈ -160) e 3º andar (`research_floor.gd`, em cima do 2º, y ≈ 8,4) → só no código.
   - Troque texto exato e pare se ele não aparecer uma única vez. Nunca rode `tools/bake_scenery.gd` nem `tools/add_exploration_rooms.gd`.
4. **Repetir na 4.7.** Se o código passou a criar ou tirar peças, refaça `cenario_ids_40.json` com `tools/ids_40.gd` no Godot 4.0 (comando no topo do arquivo).

## Conferir

Sempre escondido: sem janela, foco, mouse ou som. Um Godot por pasta de cada vez; as duas pastas podem rodar juntas.

- **4.0:** defina `NIGHTSHIFT_GODOT` com o Godot 4.0 deste PC se ele não for achado. Depois `tools/godot.ps1 -Mode mapa -Offline` e `tools/godot.ps1 -Mode test -Offline`.
- **4.7:** **não use `godot.ps1 -Mode test` da pasta 4.7: abre janela.** Use:

```powershell
$r = (Resolve-Path '..\game lucas-godot47').Path
$env:APPDATA = "$r\.local\AppData"; $env:LOCALAPPDATA = "$r\.local\LocalAppData"
. .\tools\segundo-plano.ps1
$g = (Get-Content "$r\.local\godot-path.txt" -Raw).Trim()
Invoke-SegundoPlano $g @('--audio-driver','Dummy','--disable-render-loop','--path',"$r\game",'--','--smoke-test') "$r\.local\test-47.log"
```

- Código 0 e 13 linhas `_TEST_OK` em cada versão. Falhou: leia o log, não repita às cegas.
- **As duas versões iguais:** rode `soma.gd` (nesta pasta) em cada Godot com `--headless --path <pasta>/game --script <caminho>/soma.gd -- "--saida=<pasta 4.0>/.local/soma40.json"` (e `soma47.json`), com `APPDATA`/`LOCALAPPDATA` da pasta. Depois, na pasta 4.0, `python .claude/skills/mapa-vesper/compara.py`: nenhuma porta diferente e nenhuma peça grande listada dentro do prédio.
- **Página e posição:** depois do `-Mode mapa`, `python -B tools/mapa_sketch.py` e `python -B tools/mapa_editar.py --conferir`. Ele mede se cada peça ficou onde a pessoa pôs (3 cm) e arquiva em `tools/mapa_aplicadas.json`. Não confere giro: esse, olhe numa captura. Gere a página de novo no fim, porque a revisão deixa de reclamar da altura que a pessoa escolheu.
- **Tipo de objeto novo no mapa:** entra no **fim** de `TYPES`, em `tools/mapa_objetos.py`. O histórico de correções guarda o número do tipo; no meio da lista ele acusa "objeto corrigido sumiu do jogo".
- Se `mapa_sketch.py` parar com "achado novo", a posição criou um conflito: conte à pessoa em vez de esconder o achado.

## Fechar

Registre em `docs/HANDOFF.md` o que mudou e o que não foi validado. Faça commit local nas duas pastas, conferindo o autor. **Sem push nem PR** sem a pessoa pedir. Peça para ela recarregar a página do mapa.
