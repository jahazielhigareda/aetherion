@echo off
setlocal
set ROOT=%~dp0..
set GAMEDIR=%ROOT%\game
set GODOT=%ROOT%\tools\Godot_v4.8-stable_win64_console.exe
if not exist "%GODOT%" set GODOT=%ROOT%\tools\Godot_v4.8-stable_win64.exe
for %%f in ("%ROOT%\tools\city_*.gd") do copy /Y "%%f" "%GAMEDIR%\_%%~nxf" >nul
copy /Y "%ROOT%\tools\test_city.gd" "%GAMEDIR%\_test_city.gd" >nul
"%GODOT%" --headless --path "%GAMEDIR%" --script res://_test_city.gd
set RC=%ERRORLEVEL%
del /Q "%GAMEDIR%\_city_*.gd" "%GAMEDIR%\_city_*.gd.uid" "%GAMEDIR%\_test_city.gd" "%GAMEDIR%\_test_city.gd.uid" 2>nul
exit /b %RC%
