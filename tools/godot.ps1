param(
    [ValidateSet('editor', 'run', 'check', 'test', 'prepare', 'shadows', 'export', 'mapa', 'planta', 'zoo', 'zoo-report')]
    [string]$Mode = 'editor',
    [switch]$Offline,
    # Jogar.cmd: comeca direto no capitulo (2 a 5); 1 ou 0 e o inicio normal.
    [ValidateRange(0, 5)]
    [int]$Capitulo = 0
)
$ErrorActionPreference = 'Stop'
$workspaceDirectory = Split-Path $PSScriptRoot -Parent
function Update-CurrentBranch {
    if ($Offline) { Write-Host 'Modo offline: usando a versao local.'; return }
    if (-not (Get-Command git -CommandType Application -ErrorAction SilentlyContinue)) {
        Write-Warning 'Git indisponivel; usando a versao local.'
        return
    }
    $changes = & git -C $workspaceDirectory status --porcelain
    if ($LASTEXITCODE -ne 0) { throw 'Nao foi possivel consultar o repositorio Git.' }
    if ($changes) {
        Write-Warning 'Ha alteracoes locais. Atualizacao do Git pulada para preservar seu trabalho; usando a versao local.'
        return
    }
    $branchName = & git -C $workspaceDirectory branch --show-current
    if ($LASTEXITCODE -ne 0 -or -not $branchName) { throw 'Selecione uma branch antes de atualizar o projeto.' }
    $upstream = & git -C $workspaceDirectory for-each-ref '--format=%(upstream:short)' "refs/heads/$branchName"
    if ($LASTEXITCODE -ne 0 -or -not $upstream) {
        Write-Warning 'Branch sem upstream; usando a versao local.'
        return
    }
    Write-Host "Atualizando a branch atual a partir de $upstream..."
    $previousPrompt = $env:GIT_TERMINAL_PROMPT
    $previousInteractive = $env:GCM_INTERACTIVE
    try {
        $env:GIT_TERMINAL_PROMPT = '0'
        $env:GCM_INTERACTIVE = 'Never'
        & git -C $workspaceDirectory -c http.connectTimeout=10 -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=15 fetch
        if ($LASTEXITCODE -ne 0) {
            Write-Warning 'Nao foi possivel consultar o remoto. Usando a versao local; a atualizacao ficou pendente.'
            return
        }
        $counts = & git -C $workspaceDirectory rev-list --left-right --count "HEAD...$upstream"
        if ($LASTEXITCODE -ne 0) { throw 'Nao foi possivel comparar a branch local com o remoto.' }
        $parts = ($counts.Trim() -split '\s+')
        $ahead = [int]$parts[0]
        $behind = [int]$parts[1]
        if ($ahead -gt 0 -and $behind -gt 0) {
            Write-Warning "Branches divergentes: $ahead commit(s) local(is) e $behind remoto(s). Usando a versao local; integre os commits antes de publicar."
            return
        }
        if ($behind -eq 0) {
            Write-Host 'Versao local atualizada em relacao ao remoto.'
            return
        }
        & git -C $workspaceDirectory merge --ff-only $upstream
        if ($LASTEXITCODE -ne 0) {
            Write-Warning 'Atualizacao direta indisponivel. Usando a versao local; confira o estado do Git antes de publicar.'
        }
    } finally {
        $env:GIT_TERMINAL_PROMPT = $previousPrompt
        $env:GCM_INTERACTIVE = $previousInteractive
    }
}
if ($Mode -in @('run', 'prepare')) { Update-CurrentBranch }
$godotExecutable = $env:NIGHTSHIFT_GODOT
$localConfig = Join-Path $workspaceDirectory '.local\godot-path.txt'
if (-not $godotExecutable -and (Test-Path -LiteralPath $localConfig -PathType Leaf)) {
    $godotExecutable = (Get-Content -LiteralPath $localConfig -Raw).Trim()
}
if (-not $godotExecutable) {
    $godotCommand = Get-Command godot -CommandType Application -ErrorAction SilentlyContinue
    if ($godotCommand) { $godotExecutable = $godotCommand.Source }
}
if (-not $godotExecutable) {
    # Preserve the existing portable installation, without tying it to a username.
    $godotExecutable = Join-Path $env:USERPROFILE 'Downloads\Godot_v4.0-stable_win64.exe\Godot_v4.0-stable_win64_console.exe'
}
if (-not (Test-Path -LiteralPath $godotExecutable -PathType Leaf)) {
    $fallbackGui = Join-Path $env:USERPROFILE 'Downloads\Godot_v4.0-stable_win64.exe\Godot_v4.0-stable_win64.exe'
    if (Test-Path -LiteralPath $fallbackGui -PathType Leaf) {
        $godotExecutable = $fallbackGui
    } else {
        throw 'Godot não encontrado. Defina NIGHTSHIFT_GODOT com o caminho completo do executável.'
    }
}
$projectDirectory = Join-Path (Split-Path $PSScriptRoot -Parent) 'game'
# Keep editor settings and runtime data local to this workspace.
$localData = Join-Path (Split-Path $PSScriptRoot -Parent) '.local'
$env:APPDATA = Join-Path $localData 'AppData'
$env:LOCALAPPDATA = Join-Path $localData 'LocalAppData'
New-Item -ItemType Directory -Force -Path $env:APPDATA, $env:LOCALAPPDATA | Out-Null
function Prepare-Imports {
    Write-Host 'Verificando e atualizando o cache de importacao do Godot...'
    $lock = $null
    $process = $null
    $outputPath = Join-Path $localData 'launch-import.log'
    $errorPath = Join-Path $localData 'launch-import-errors.log'
    try {
        $lock = [System.IO.File]::Open((Join-Path $localData 'launch-import.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
        $process = Start-Process -FilePath $godotExecutable -ArgumentList @('--headless', '--editor', '--path', ('"' + $projectDirectory + '"'), '--', '--nightshift-prepare') -RedirectStandardOutput $outputPath -RedirectStandardError $errorPath -WindowStyle Hidden -PassThru
        $null = $process.Handle
        $timer = [System.Diagnostics.Stopwatch]::StartNew()
        while (-not $process.WaitForExit(1000)) {
            if ($timer.Elapsed.TotalSeconds -gt 180) {
                $process.Kill()
                throw 'A importacao excedeu 3 minutos. Consulte .local/launch-import-errors.log ou abra o editor.'
            }
        }
        $process.WaitForExit()
        $process.Refresh()
        $outputText = [System.IO.File]::ReadAllText($outputPath)
        # The editor can log stale-resource errors before repairing them. The
        # plugin's marker confirms the final state after the import scan.
        if ($process.ExitCode -ne 0 -or $outputText -notmatch 'NIGHTSHIFT_IMPORT_READY') {
            throw "Importacao nao concluida (codigo $($process.ExitCode)). Consulte $outputPath e $errorPath."
        }
        Write-Host 'Cache atualizado. Assets prontos.'
    } finally {
        if ($null -ne $process) {
            if (-not $process.HasExited) { $process.Kill() }
            $process.Dispose()
        }
        if ($null -ne $lock) { $lock.Dispose() }
    }
}
if ($Mode -in @('run', 'prepare', 'check', 'test', 'shadows', 'export', 'mapa', 'planta', 'zoo', 'zoo-report')) { Prepare-Imports }
# Testes e ferramentas renderizam numa area de trabalho invisivel e sem som,
# para nao tomar foco, mouse nem tela de quem esta usando o computador.
function Invoke-GodotOculto([string]$Flag) {
    . (Join-Path $PSScriptRoot 'segundo-plano.ps1')
    $log = Join-Path $localData ('godot' + $Flag + '.log')
    exit (Invoke-SegundoPlano $godotExecutable @('--audio-driver', 'Dummy', '--disable-render-loop', '--path', $projectDirectory, '--', $Flag) $log)
}
switch ($Mode) {
    'editor' { & $godotExecutable --path $projectDirectory --editor }
    'run' {
        # Fechar a janela do jogo pelo X ou Alt+F4 devolve codigo diferente de
        # zero no Godot 4.0, e o Jogar.cmd dizia 'Nao foi possivel iniciar o
        # jogo' depois de uma partida normal. Se ele rodou alguns segundos,
        # abriu: o encerramento conta como normal. Falha na abertura continua
        # sendo acusada.
        # ponytail: limiar de tempo; crash no meio da partida tambem sai como 0.
        $inicio = Get-Date
        $argumentos = @('--path', $projectDirectory)
        if ($Capitulo -ge 2) { $argumentos += @('--', "--capitulo=$Capitulo") }
        & $godotExecutable @argumentos
        if ($LASTEXITCODE -ne 0 -and ((Get-Date) - $inicio).TotalSeconds -ge 15) {
            Write-Host "Jogo encerrado (codigo $LASTEXITCODE ao fechar a janela)."
            exit 0
        }
    }
    'check' {
        foreach ($scriptFile in (Get-ChildItem -LiteralPath (Join-Path $projectDirectory 'scripts') -Filter '*.gd' -Recurse)) {
            # Use Godot's canonical resource path so class_name scripts are not
            # loaded a second time under a Windows absolute-path identity.
            $resourcePath = 'res://' + $scriptFile.FullName.Substring($projectDirectory.Length + 1).Replace('\', '/')
            & $godotExecutable --headless --path $projectDirectory --check-only --script $resourcePath
            if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        }
    }
    # Captures explicitly draw frames; background/minimized windows must not stall physics tests.
    'test' { Invoke-GodotOculto '--smoke-test' }
    # Classifica o cenario em sombra fixa x dinamica; escreve docs/shadow-map.md.
    'shadows' { Invoke-GodotOculto '--map-shadows' }
    # Grava o predio estatico como cena, para assar o lightmap no editor.
    'export' { Invoke-GodotOculto '--export-scene' }
    # Mapa montado em caixas (.local/map-export.json), para docs/mapa.
    'mapa' { Invoke-GodotOculto '--map-export' }
    # Fotos de cima de cada andar, o fundo do mapa do tablet (Tab).
    'planta' { Invoke-GodotOculto '--floor-plan' }
    # Asset zoo: todos os modelos em grade, com o peso que cada um gera.
    'zoo' { & $godotExecutable --path $projectDirectory 'res://scenes/zoo.tscn' }
    # Mesma medicao, sem janela: imprime a tabela em docs/asset-weights.md.
    'zoo-report' {
        $reportPath = Join-Path $workspaceDirectory 'docs/asset-weights.md'
        $saida = & $godotExecutable --headless --path $projectDirectory 'res://scenes/zoo.tscn' -- --zoo-report
        if ($LASTEXITCODE -ne 0) { $saida; exit $LASTEXITCODE }
        $tabela = $saida | Select-String -Pattern '^\|' | ForEach-Object { $_.Line }
        if (-not $tabela) { $saida; throw 'zoo-report nao produziu tabela.' }
        @('# Peso dos assets', '', ('Gerado por `tools\godot.ps1 -Mode zoo-report` em ' + (Get-Date -Format 'yyyy-MM-dd') + '.'), '') + $tabela |
            Set-Content -LiteralPath $reportPath -Encoding UTF8
        Write-Host ('Escrito ' + $reportPath)
    }
    'prepare' { exit 0 }
}
exit $LASTEXITCODE
