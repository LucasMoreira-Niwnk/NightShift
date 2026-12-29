# Assa cenas no editor sem janela visivel (area de trabalho invisivel).
# Uso: tools/assar.ps1 res://scenes/bake/terreo.tscn [mais cenas...]
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Cenas)
$ErrorActionPreference = 'Stop'
$w = Split-Path $PSScriptRoot -Parent
. (Join-Path $w 'tools/segundo-plano.ps1')
$env:APPDATA = Join-Path $w '.local\AppData'
$env:LOCALAPPDATA = Join-Path $w '.local\LocalAppData'
$exe = (Get-Content (Join-Path $w '.local\godot-path.txt') -Raw).Trim()
$falhou = 0
foreach ($cena in $Cenas) {
    $nome = [IO.Path]::GetFileNameWithoutExtension($cena)
    $log = Join-Path $w ".local\assar-$nome.log"
    # O editor reabre as abas da ultima vez; com as cenas pesadas do bake
    # abertas em segundo plano o bake seguinte travava (laco dormindo).
    $layout = Join-Path $w 'game\.godot\editor\editor_layout.cfg'
    if (Test-Path $layout) { (Get-Content $layout) -replace '^open_scenes=.*$', 'open_scenes=PackedStringArray()' -replace '^current_scene=.*$', 'current_scene=""' | Set-Content $layout }
    $inicio = Get-Date
    # D3D12: na area de trabalho invisivel o Vulkan fica quase 1 s parado por
    # peca. Medido: 303 pecas, 389 s -> 102 s; 50 caixas, 68 s -> 6 s.
    $codigo = Invoke-SegundoPlano $exe @('--editor', '--path', (Join-Path $w 'game'), '--audio-driver', 'Dummy', '--disable-vsync', '--rendering-driver', 'd3d12', '--', "--assar=$cena") $log 480 *>&1 | Select-Object -Last 1
    $linhas = Select-String -Path $log -Pattern 'ASSAR|Done baking' | ForEach-Object { $_.Line }
    Write-Output ("== {0} ({1:n0} min, codigo {2})" -f $nome, ((Get-Date) - $inicio).TotalMinutes, $codigo)
    $linhas | Write-Output
    if (-not ($linhas -match 'ASSAR_FIM falhas=0')) { $falhou++ }
}
exit $falhou
