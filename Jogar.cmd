@echo off
rem A escolha de capitulo agora fica no menu principal do jogo.
rem Para pular direto: tools\godot.ps1 -Mode run -Capitulo N
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\godot.ps1" -Mode run
if errorlevel 1 (
    echo Nao foi possivel iniciar o jogo. Confira a mensagem acima.
    pause
    exit /b 1
)
