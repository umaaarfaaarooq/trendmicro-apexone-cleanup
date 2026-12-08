@echo off
REM ============================================================
REM  Remove Trend Micro (Apex One / Endpoint Basecamp / Vision One)
REM  Right-click this file and choose "Run as administrator".
REM
REM  Order: close Trend Micro tasks first, then back up and delete.
REM  Backups are written to %USERPROFILE%\Documents before any
REM  registry key is removed.
REM
REM  NOTE: this only removes a leftover / self-protection-off agent.
REM  A live, tamper-protected agent cannot be killed this way; its
REM  processes will simply restart. If this PC is company-managed,
REM  the Trend Micro agent may be reinstalled by Intune.
REM ============================================================

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Not running as administrator.
    echo Right-click this file and choose "Run as administrator".
    pause
    exit /b 1
)

setlocal
for /f "tokens=2 delims==" %%I in ('wmic os get localdatetime /value 2^>nul ^| find "="') do set DT=%%I
set STAMP=%DT:~0,8%-%DT:~8,6%
set BACKUP=%USERPROFILE%\Documents\TrendMicro-backup-%STAMP%
mkdir "%BACKUP%" 2>nul
echo Backups go to: %BACKUP%
echo.

echo [1] Closing Trend Micro tasks...
for %%P in (
    EndpointBasecamp.exe
    AOTAgent.exe
    Ntrtscan.exe
    TmListen.exe
    PccNTMon.exe
    CNTAoSMgr.exe
    TmCCSF.exe
    coreServiceShell.exe
    coreFrameworkHost.exe
    SupportConnector.exe
) do taskkill /f /im %%P /t >nul 2>&1
echo     done.
echo.

echo [2] Backing up and removing services...
for %%S in (
    AOTAgentSvc
    "Trend Micro Endpoint Basecamp"
    ntrtscan
    tmlisten
    TmCCSF
    Amsp
) do (
    reg export "HKLM\SYSTEM\CurrentControlSet\Services\%%~S" "%BACKUP%\svc-%%~S.reg" /y >nul 2>&1
    sc stop   %%S >nul 2>&1
    sc delete %%S >nul 2>&1
)
echo     done.
echo.

echo [3] Backing up and removing registry keys...
reg export "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{1841AFE1-4BA7-44D4-8700-6ACF860A8ED1}" "%BACKUP%\uninstall-entry.reg" /y >nul 2>&1
reg delete "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\{1841AFE1-4BA7-44D4-8700-6ACF860A8ED1}" /f >nul 2>&1
reg export "HKLM\SOFTWARE\TrendMicro" "%BACKUP%\TrendMicro-key.reg" /y >nul 2>&1
reg delete "HKLM\SOFTWARE\TrendMicro" /f >nul 2>&1
reg export "HKLM\SOFTWARE\WOW6432Node\TrendMicro" "%BACKUP%\TrendMicro-key-wow64.reg" /y >nul 2>&1
reg delete "HKLM\SOFTWARE\WOW6432Node\TrendMicro" /f >nul 2>&1
echo     done.
echo.

echo [4] Deleting folders...
for %%D in (
    "C:\Program Files (x86)\Trend Micro"
    "C:\Program Files\Trend Micro"
    "C:\ProgramData\Trend Micro"
) do if exist %%D rmdir /s /q %%D
echo     done.
echo.

echo === Verification ===
tasklist | find /i "EndpointBasecamp" >nul && (echo Processes:       STILL RUNNING) || (echo Processes:       none)
sc query "Trend Micro Endpoint Basecamp" >nul 2>&1 && (echo Basecamp service: STILL PRESENT) || (echo Basecamp service: removed)
if exist "C:\Program Files (x86)\Trend Micro" (echo PF x86 folder:   STILL PRESENT) else (echo PF x86 folder:   removed)
if exist "C:\ProgramData\Trend Micro" (echo ProgramData:     STILL PRESENT) else (echo ProgramData:     removed)
echo.
echo If anything still shows STILL PRESENT, a live tamper-protected
echo agent is blocking it. Ask IT to remove it from their console.
echo.
pause
endlocal
