@rem win tests through nkcmd. Usage: tests\test-win.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\win-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\win.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" win --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "win - windows: list, activate, min, max, close, topmost, wait, keys" "--help: first line"
@call "%N%" win --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" win >"%T%\o.txt"
@set "RC=%ERRORLEVEL%"
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "LINES=%%C"
@if "%RC%" == "%LINES%" (@call :ok "list: errorlevel = lines (%RC%)") else (@call :fail "list: errorlevel %RC%, lines %LINES%")
@call "%N%" win no-such-window-title-xyz min >"%T%\o.txt"
@call :rc 1 "action on a missing window: 1 failure"
@call :first "no-such-window-title-xyz FAIL MIN NOTFOUND" "action on a missing window: line"
@call "%N%" win wait no-such-window-title-xyz --timeout 1 >"%T%\o.txt"
@call :rc 0 "wait: timeout gives 0"
@call "%N%" win x fly >NUL 2>NUL
@call :rc -1 "unknown action: -1"
@if not "%NKTEST_UI%" == "1" (@echo # window checks skipped: set NKTEST_UI=1&@goto win.done)
@set "W=NKTEST-WIN-%RANDOM%"
@start "" /b "%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -WindowStyle Hidden -Command "Add-Type -AssemblyName System.Windows.Forms; $f=New-Object Windows.Forms.Form; $f.Text='%W%'; $f.Width=300; $f.Height=120; [void]$f.ShowDialog()"
@call "%N%" win wait %W% --timeout 20 >"%T%\o.txt"
@call :rc 1 "wait: the window appears"
@call "%N%" win %W% min >"%T%\o.txt"
@call :has " OK MIN" "min"
@call "%N%" win %W% restore >NUL
@call "%N%" win %W% top >"%T%\o.txt"
@call :has " OK TOP" "top"
@call "%N%" win %W% close >"%T%\o.txt"
@call :has " OK CLOSE" "close"
@"%WinDir%\System32\ping.exe" -n 3 127.0.0.1 >NUL
@call "%N%" win %W% >"%T%\o.txt"
@call :rc 0 "the window is closed"
:win.done

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
