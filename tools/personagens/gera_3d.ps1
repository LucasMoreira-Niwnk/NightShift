# Gera os modelos 3D (.glb) de docs/personagens/modelos numa area de trabalho invisivel (~5 min para todos).
# Precisa de Python com numpy, scipy e pillow, e do Godot 4.0. Rostos, cores e acessorios ficam em gente.json.
# So uma pessoa: -Pessoa daniel. Os arquivos temporarios passam de 1 GB e sao apagados no fim.
param([Parameter(Mandatory)][string]$Godot, [string]$Pessoa = '')
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../segundo-plano.ps1"
$tmp = Join-Path ([IO.Path]::GetTempPath()) "nightshift-3d-$PID"
New-Item -ItemType Directory -Force "$tmp/projeto" | Out-Null
"config_version=5`n[application]`nconfig/name=`"personagens`"`n[rendering]`nrenderer/rendering_method=`"forward_plus`"`n" | Set-Content "$tmp/projeto/project.godot"
Copy-Item "$PSScriptRoot/*" $tmp -Include *.comp, *.gd, *.py, *.json
$pecas = Get-Content "$PSScriptRoot/malhas.json" -Raw | ConvertFrom-Json
if ($Pessoa) { $pecas = @($pecas | Where-Object nome -match "^(cabeca|corpo|mao|acess)_$Pessoa$") }
if (-not $pecas) { throw "Pessoa '$Pessoa' nao existe em malhas.json" }
ConvertTo-Json @($pecas) | Set-Content "$tmp/lista.json"
$env:GENTE = $tmp -replace '\\', '/'; $env:TRABALHO = 'lista.json'

function Invoke-Etapa([string]$etapa) {
    $env:ETAPA = $etapa
    $codigo = Invoke-SegundoPlano $Godot @('--audio-driver', 'Dummy', '--path', "$tmp/projeto", '--script', "$tmp/malha.gd") "$tmp/log.txt" 10
    if ($codigo -ne 0) { Get-Content "$tmp/log.txt" -Tail 15; throw "Falhou na etapa $etapa" }
}
function Invoke-Py([string[]]$argumentos) {
    # Entrada vazia: sem isso o Python pode ficar esperando o teclado.
    $null | python.exe @argumentos
    if ($LASTEXITCODE -ne 0) { throw "Falhou: $argumentos" }
}

Push-Location $tmp
try {
    Invoke-Etapa 'grade'; Invoke-Py 'malha.py', 'rede', 'lista.json'
    Invoke-Etapa 'malha'; Invoke-Py 'malha.py', 'texel', 'lista.json'
    Invoke-Etapa 'cor'; Invoke-Py 'modelo.py', 'lista.json'
    Copy-Item "$tmp/modelos" "$PSScriptRoot/../../docs/personagens" -Recurse -Force
}
finally { Pop-Location; Remove-Item $tmp -Recurse -Force }
