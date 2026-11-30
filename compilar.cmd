@echo off
rem Gera os arquivos de exemplo, compila os exemplos com janela (sem abrir) e de
rem impressao (sem imprimir), e compila e roda os testes em Win32 e Win64.
rem Uso: compilar.cmd [Debug|Release]
rem Saida: 0 = tudo certo; 1 = falha; 2 = exemplos gerados, mas testes nao executados.
rem Ajustes da sua maquina (opcionais) vao em local\ambiente.cmd; veja ambiente.exemplo.cmd.
setlocal
cd /d "%~dp0"
set "CONFIG=%~1"
if "%CONFIG%"=="" set "CONFIG=Debug"
if exist "local\ambiente.cmd" call "local\ambiente.cmd"
if "%BDS_BIN%"=="" set "BDS_BIN=%ProgramFiles(x86)%\Embarcadero\Studio\19.0\bin"
if not exist "%BDS_BIN%\rsvars.bat" goto semdelphi
call "%BDS_BIN%\rsvars.bat"

echo === Icone do projeto (recursos\remalina.rc)
"%BDS_BIN%\brcc32.exe" -fo recursos\remalina.res recursos\remalina.rc || goto falha

echo === Exemplos
msbuild exemplos\ExemplosRemalina.dproj /t:Build /p:Config=%CONFIG% /p:Platform=Win32 /v:minimal /nologo || goto falha
"bin\Win32\%CONFIG%\ExemplosRemalina.exe" exemplos\saida || goto falha

for %%P in (Win32 Win64) do (
  echo === Exemplo de impressao %%P %CONFIG%
  msbuild exemplos\ImpressaoRemalina.dproj /t:Build /p:Config=%CONFIG% /p:Platform=%%P /v:minimal /nologo || goto falha
)
rem "gerar" so grava arquivos; nada e enviado a impressora.
"bin\Win32\%CONFIG%\ImpressaoRemalina.exe" gerar exemplos\saida || goto falha

for %%P in (Win32 Win64) do (
  echo === Exemplo com janela %%P %CONFIG%
  msbuild exemplos\PreVisualizacaoRemalina.dproj /t:Build /p:Config=%CONFIG% /p:Platform=%%P /v:minimal /nologo || goto falha
)

rem Alguns Delphi (como o 10.2) nao trazem o DUnitX para Win32: ai sao necessarios os fontes.
if not "%DUNITX%"=="" goto testes
if exist "%BDS%\lib\win32\release\DUnitX.TestFramework.dcu" goto testes
echo.
echo === ATENCAO: os testes NAO foram executados.
echo Baixe o DUnitX e defina DUNITX com a pasta dos fontes. Veja ambiente.exemplo.cmd.
exit /b 2

:testes
for %%P in (Win32 Win64) do (
  echo === Testes %%P %CONFIG%
  msbuild testes\RemalinaTestes.dproj /t:Build /p:Config=%CONFIG% /p:Platform=%%P /v:minimal /nologo || goto falha
  "bin\%%P\%CONFIG%\RemalinaTestes.exe" || goto falha
)

echo === Tudo certo
exit /b 0

:semdelphi
echo Delphi nao encontrado em "%BDS_BIN%". Defina BDS_BIN com a pasta bin do Delphi.
exit /b 1

:falha
echo === FALHOU
exit /b 1
