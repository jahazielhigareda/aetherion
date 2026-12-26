@echo off
rem Lanzador de la prueba de Valdoria rehecha (Fase B) para Windows.
setlocal
cd /d "%~dp0.."
set "GAME=%CD%\game"
set "GODOT=%CD%\tools\Godot_v4.8-stable_win64_console.exe"
if not exist "%GODOT%" set "GODOT=%CD%\tools\Godot_v4.8-stable_win64.exe"
for %%F in ("%CD%\tools\city_*.gd") do copy /Y "%%F" "%GAME%\_%%~nxF" >nul
copy /Y "%CD%\tools\test_city_gen.gd" "%GAME%\_test_city_gen.gd" >nul
"%GODOT%" --headless --path game --script res://_test_city_gen.gd
set "RC=%ERRORLEVEL%"
del /Q "%GAME%\_city_*.gd" "%GAME%\_city_*.gd.uid" "%GAME%\_test_city_gen.gd" "%GAME%\_test_city_gen.gd.uid" 2>nul
exit /b %RC%
