@echo off
echo NIGHTSHIFT - por onde comecar?
echo   1  Inicio (capitulo 1, terreo)
echo   2  Capitulo 2 - Registros Incompletos (segundo andar)
echo   3  Capitulo 3 - O Funcionario Ausente (setor de pesquisa, sem registro)
echo   4  Capitulo 4 - O Protocolo (pesquisa e recepcao falsa)
echo   5  Capitulo 5 - Ultima Transmissao (subsolo e simulacao)
choice /C 12345 /T 10 /D 1 /M "Escolha (inicio em 10 s)"
set CAPITULO=%errorlevel%
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\godot.ps1" -Mode run -Capitulo %CAPITULO%
if errorlevel 1 (
    echo Nao foi possivel iniciar o jogo. Confira a mensagem acima.
    pause
    exit /b 1
)
