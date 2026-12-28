# Redesenha docs/personagens numa area de trabalho invisivel (~80 s).
# Cores, rostos e cabelos ficam em gente.json; o desenho, em cena.comp.
param([Parameter(Mandatory)][string]$Godot, [string]$Trabalho = 'trabalho.json', [string]$Destino = '../../docs/personagens')
. "$PSScriptRoot/../segundo-plano.ps1"
$tmp = Join-Path ([IO.Path]::GetTempPath()) 'nightshift-personagens'
New-Item -ItemType Directory -Force $tmp | Out-Null
"config_version=5`n[application]`nconfig/name=`"personagens`"`n" | Set-Content "$tmp/project.godot"
$env:GENTE = $PSScriptRoot -replace '\\', '/'; $env:TRABALHO = $Trabalho; $env:DESTINO = $Destino
$codigo = Invoke-SegundoPlano $Godot @('--audio-driver', 'Dummy', '--path', $tmp, '--script', "$PSScriptRoot\desenha.gd") "$tmp\log.txt" 5
Select-String "$tmp\log.txt" -Pattern '^FIM' | ForEach-Object Line
exit $codigo
