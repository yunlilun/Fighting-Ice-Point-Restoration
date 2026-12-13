@echo off
setlocal enabledelayedexpansion
chcp 936 >nul 2>&1

set "BASEDIR=%~dp0"
if "!BASEDIR:~-1!"=="\" set "BASEDIR=!BASEDIR:~0,-1!"
set "LANGDIR=!BASEDIR!\lang"
set "HIVENAME=LunYunLi_KD_Hive"
set "SOFTNAME=LunYunLi_SW_Hive"

title 冰点还原一键斩杀

:: ---------- 选择语言 ----------
call :pick_lang
if errorlevel 1 (
    echo 未找到语言包 / Language packs not found.
    pause
    exit /b 1
)
call :load_lang "!LANG!"
if errorlevel 1 exit /b 1

:: ---------- PE 环境检查 ----------
if /i "%SystemDrive%"=="X:" goto :main_menu
cls
echo ============================================================
echo   !TITLE!
echo ============================================================
echo.
echo !PE_WARN!
echo !PE_CONTINUE!
pause >nul

:main_menu
cls
echo ============================================================
echo   !TITLE!
echo   !AUTHOR!
echo   !HOMEPAGE!
echo ============================================================
echo.
echo   [1] !MENU_KILL!
echo   [2] !MENU_PW!
echo   [3] !MENU_EXIT!
echo.
set /p "CHOICE=!MENU_PROMPT! "
if "!CHOICE!"=="1" goto :do_kill
if "!CHOICE!"=="2" goto :do_password
if "!CHOICE!"=="3" exit /b 0
goto :main_menu

:: ==================== 密码提取 / 清除 ====================
:do_password
cls
echo ============================================================
echo   !MENU_PW!
echo ============================================================
echo.
echo !PW_DESC!
echo.

set "DRIVE="
set /p "DRIVE=!INPUT_DRIVE!"
if not defined DRIVE goto :do_password
set "DRIVE=!DRIVE:~0,1!"
set "OK="
for %%d in (A B C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if /i "!DRIVE!"=="%%d" set "OK=1"
)
if not defined OK (
    echo !DRIVE_INVALID!
    echo.
    pause
    goto :do_password
)
for %%d in (A B C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if /i "!DRIVE!"=="%%d" set "DRIVE=%%d"
)
set "SYSTEMHIVE=!DRIVE!:\Windows\system32\config\SYSTEM"
set "SOFTWAREHIVE=!DRIVE!:\Windows\system32\config\SOFTWARE"
set "PERSI0=!DRIVE!:\Persi0.sys"

if not exist "!SYSTEMHIVE!" (
    echo !DRIVE_INVALID!
    pause
    goto :do_password
)

echo.
echo   [1] !PW_EXTRACT!
echo   [2] !PW_CLEAR!
echo   [3] !PW_BACK!
echo.
set /p "PWCHOICE=!MENU_PROMPT! "
if "!PWCHOICE!"=="1" goto :pw_extract
if "!PWCHOICE!"=="2" goto :pw_clear
if "!PWCHOICE!"=="3" goto :main_menu
goto :do_password

:: ---------- 提取密码哈希 ----------
:pw_extract
set "OUTFILE=!DRIVE!:\PasswordHash.txt"
echo.
echo !PW_EXTRACTING! "!OUTFILE!"
> "!OUTFILE!" echo Deep Freeze Password Hash Extract
>>"!OUTFILE!" echo Drive: !DRIVE!
>>"!OUTFILE!" echo Time:  %date% %time%
>>"!OUTFILE!" echo.

:: 1) 从 SOFTWARE hive 读 PasswordHash
if exist "!SOFTWAREHIVE!" (
    reg unload "HKLM\!SOFTNAME!" >nul 2>&1
    reg load "HKLM\!SOFTNAME!" "!SOFTWAREHIVE!" >nul 2>&1
    if not errorlevel 1 (
        for /f "tokens=2,*" %%a in ('reg query "HKLM\!SOFTNAME!\Faronics\Deep Freeze" /v PasswordHash 2^>nul') do (
            >>"!OUTFILE!" echo [SOFTWARE\Faronics\Deep Freeze]
            >>"!OUTFILE!" echo PasswordHash = %%b
        )
        for /f "tokens=2,*" %%a in ('reg query "HKLM\!SOFTNAME!\WOW6432Node\Faronics\Deep Freeze" /v PasswordHash 2^>nul') do (
            >>"!OUTFILE!" echo [SOFTWARE\WOW6432Node\Faronics\Deep Freeze]
            >>"!OUTFILE!" echo PasswordHash = %%b
        )
        reg unload "HKLM\!SOFTNAME!" >nul 2>&1
    )
)

:: 2) 从 Persi0.sys 提取（复制一份，不修改原文件）
if exist "!PERSI0!" (
    >>"!OUTFILE!" echo.
    >>"!OUTFILE!" echo [Persi0.sys]
    copy /y "!PERSI0!" "%TEMP%\_persi0.bin" >nul 2>&1
    if exist "%TEMP%\_persi0.bin" (
        for /f "skip=1 tokens=1,*" %%a in ('certutil -encode "%TEMP%\_persi0.bin" "%TEMP%\_persi0.b64" ^& type "%TEMP%\_persi0.b64"') do (
            >>"!OUTFILE!" echo %%a%%b
        )
        del /f /q "%TEMP%\_persi0.bin" "%TEMP%\_persi0.b64" >nul 2>&1
    )
)

>>"!OUTFILE!" echo.
>>"!OUTFILE!" echo NOTE: Hash only, cannot be reversed to plaintext.
echo.
echo !PW_DONE!
echo !PW_FILE! "!OUTFILE!"
pause
goto :do_password

:: ---------- 清除密码哈希 ----------
:pw_clear
echo.
echo !PW_CLEAR_CONFIRM!
call :confirm "!PW_CLEAR_ASK!" "!TITLE!"
if errorlevel 1 goto :do_password

set "BAKSW=!DRIVE!:\SOFTWARE.bak"
set "BAKPER=!DRIVE!:\Persi0.sys.bak"

:: 1) 备份 SOFTWARE
if exist "!SOFTWAREHIVE!" (
    copy /y "!SOFTWAREHIVE!" "!BAKSW!" >nul 2>&1
    reg unload "HKLM\!SOFTNAME!" >nul 2>&1
    reg load "HKLM\!SOFTNAME!" "!SOFTWAREHIVE!" >nul 2>&1
    if not errorlevel 1 (
        reg delete "HKLM\!SOFTNAME!\Faronics\Deep Freeze" /v PasswordHash /f >nul 2>&1
        reg delete "HKLM\!SOFTNAME!\WOW6432Node\Faronics\Deep Freeze" /v PasswordHash /f >nul 2>&1
        reg unload "HKLM\!SOFTNAME!" >nul 2>&1
    )
)

:: 2) 备份并删除 Persi0.sys（删除后冰点视为无密码）
if exist "!PERSI0!" (
    copy /y "!PERSI0!" "!BAKPER!" >nul 2>&1
    del /f /q "!PERSI0!" >nul 2>&1
)

echo.
echo !PW_CLEAR_OK!
echo !PW_BACKUP! "!BAKSW!" "!BAKPER!"
pause
goto :do_password

:: ==================== 冰点破解（原有流程） ====================
:do_kill
cls
echo ============================================================
echo   !TITLE!
echo   !AUTHOR!
echo   !HOMEPAGE!
echo ============================================================
echo.
echo !DESC!
echo.

:input_drive
set "DRIVE="
set /p "DRIVE=!INPUT_DRIVE!"
if not defined DRIVE goto :input_drive
set "DRIVE=!DRIVE:~0,1!"
set "OK="
for %%d in (A B C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if /i "!DRIVE!"=="%%d" set "OK=1"
)
if not defined OK (
    echo !DRIVE_INVALID!
    echo.
    goto :input_drive
)
for %%d in (A B C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if /i "!DRIVE!"=="%%d" set "DRIVE=%%d"
)
set "HIVE=!DRIVE!:\Windows\system32\config\SYSTEM"
if not exist "!HIVE!" (
    echo !DRIVE_INVALID!
    echo.
    goto :input_drive
)

call :confirm "!CONFIRM_MSG!" "!TITLE!"
if errorlevel 1 goto :main_menu

echo.
echo !STEP_BACKUP!
set "BAK=!DRIVE!:\SYSTEM.bak"
set "BAK2=!DRIVE!:\SYSTEM.bak2"
if exist "!BAK!" (
    if exist "!BAK2!" del /f /q "!BAK2!" >nul 2>&1
    move /y "!BAK!" "!BAK2!" >nul 2>&1
)
copy /y "!HIVE!" "!BAK!" >nul 2>&1
if not exist "!BAK!" (
    call :msg "!BACKUP_FAIL!" "!TITLE!"
    goto :fail
)
echo !BACKUP_OK! !BAK!

reg unload "HKLM\!HIVENAME!" >nul 2>&1
echo !STEP_LOAD!
reg load "HKLM\!HIVENAME!" "!HIVE!" >nul 2>&1
if errorlevel 1 (
    call :msg "!LOAD_FAIL!" "!TITLE!"
    goto :fail
)
set "HIVELOADED=1"

echo !STEP_PATCH!
set "PATCHED=0"
for %%C in (ControlSet001 ControlSet002 ControlSet003) do (
    reg query "HKLM\!HIVENAME!\%%C" >nul 2>&1
    if not errorlevel 1 (
        call :patch_one "%%C"
        set /a PATCHED+=1
        echo   - !PATCH_DONE! %%C
    ) else (
        echo   - !PATCH_SKIP! %%C
    )
)
if !PATCHED!==0 (
    call :msg "!NO_CONTROLSET!" "!TITLE!"
    goto :fail
)

echo !STEP_VERIFY!
set "VFAIL="
for %%C in (ControlSet001 ControlSet002 ControlSet003) do (
    reg query "HKLM\!HIVENAME!\%%C\services\DeepFrz" >nul 2>&1
    if not errorlevel 1 set "VFAIL=1"
)
if defined VFAIL (echo !VERIFY_FAIL_MSG!) else (echo !VERIFY_OK!)

echo !STEP_UNLOAD!
reg unload "HKLM\!HIVENAME!" >nul 2>&1
if errorlevel 1 reg unload "HKLM\!HIVENAME!" >nul 2>&1
set "HIVELOADED=0"

echo.
echo ============================================================
echo !SUCCESS!
echo !BAK_PATH! !BAK!
echo !RESTORE_HINT! !HIVE!
echo ============================================================
echo.
call :confirm "!REBOOT_ASK!" "!TITLE!"
if not errorlevel 1 shutdown /r /t 0
pause
goto :main_menu

:fail
if defined HIVELOADED if "!HIVELOADED!"=="1" (
    reg unload "HKLM\!HIVENAME!" >nul 2>&1
    set "HIVELOADED=0"
)
if defined BAK if exist "!BAK!" (
    copy /y "!BAK!" "!HIVE!" >nul 2>&1
)
echo.
echo !FAIL!
echo !RESTORE_HINT! !HIVE!
pause
goto :main_menu

:: ================== 子程序 ==================

:pick_lang
set "N=0"
for %%f in ("!LANGDIR!\*.dat") do (
    set /a N+=1
    set "LANG_!N!=%%~nf"
)
if !N!==0 exit /b 1
if !N!==1 (
    set "LANG=!LANG_1!"
    exit /b 0
)
if exist "!BASEDIR!\ui.vbs" (
    set "PICKED="
    for /f "delims=" %%r in ('cscript //nologo "!BASEDIR!\ui.vbs" pick_lang "!LANGDIR!" 2^>nul') do set "PICKED=%%r"
    if defined PICKED if exist "!LANGDIR!\!PICKED!.dat" (
        set "LANG=!PICKED!"
        exit /b 0
    )
)
echo !LANG_PROMPT!
for /l %%i in (1,1,!N!) do echo   %%i. !LANG_%%i!
set /p "SEL=Select [1-!N!]: "
if not defined SEL set "SEL=1"
call set "LANG=%%LANG_!SEL!%%"
if not defined LANG set "LANG=!LANG_1!"
exit /b 0

:load_lang
set "LANG=%~1"
set "LANG_FILE=!LANGDIR!\!LANG!.dat"
if not exist "!LANG_FILE!" exit /b 1
for /f "usebackq tokens=1,* delims==" %%a in ("!LANG_FILE!") do (
    set "K=%%a"
    set "V=%%b"
    if not "!K!"=="" if not "!K:~0,1!"=="#" set "!K!=!V!"
)
exit /b 0

:patch_one
set "CS=%~1"
set "BASE=HKLM\!HIVENAME!\!CS!"
reg delete "!BASE!\Control\Class\{71A27CDD-812A-11D0-BEC7-08002BE2092F}" /v UpperFilters /f >nul 2>&1
for %%S in (
    services\DeepFrz
    services\DfDiskLo
    services\DFFilter
    services\DFServ
    services\eventlog\System\DeepFrz
    services\FarDisk
    services\FarSpace
) do reg delete "!BASE!\%%S" /f >nul 2>&1
reg add "!BASE!\Control\Class\{4D36E967-E325-11CE-BF1-08002BE10318}" /v UpperFilters /t REG_MULTI_SZ /d PartMgr /f >nul 2>&1
reg add "!BASE!\Control\Class\{4D36E967-E325-11CE-BF1-08002BE10318}" /v LowerFilters /t REG_MULTI_SZ /d iaStorF /f >nul 2>&1
reg add "!BASE!\Control\Class\{4D36E96B-E325-11CE-BF1-08002BE10318}" /v UpperFilters /t REG_MULTI_SZ /d kbdclass /f >nul 2>&1
reg add "!BASE!\Control\Class\{4D36E96F-E325-11CE-BF1-08002BE10318}" /v UpperFilters /t REG_MULTI_SZ /d mouclass /f >nul 2>&1
set "SNDKEY=HKEY_LOCAL_MACHINE\!HIVENAME!\!CS!\Control\Class\{4D36E96C-E325-11CE-BF1-08002BE10318}\0000\Settings\Drv8311_DevType_0662_SS1025102a"
set "REGFILE=%TEMP%\_tmp_pcoss.reg"
>"!REGFILE!" echo Windows Registry Editor Version 5.00 2>nul
if exist "!REGFILE!" (
    >>"!REGFILE!" echo.
    >>"!REGFILE!" echo [!SNDKEY!]
    >>"!REGFILE!" echo "PCOSS"=hex:38,ad,42,a8,bf,0d,92,3b,3f,8e,0a,60,e3,3d,2a,a0,a2,75,64,81,35,84,2d,dd,8c,01,e5,46,66,ce,bc,12
    reg import "!REGFILE!" >nul 2>&1
    del /f /q "!REGFILE!" >nul 2>&1
)
exit /b 0

:msg
if exist "!BASEDIR!\ui.vbs" (
    cscript //nologo "!BASEDIR!\ui.vbs" msg "%~1" "%~2" >nul 2>&1
    if not errorlevel 1 exit /b 0
)
echo.
echo %~1
exit /b 0

:confirm
if exist "!BASEDIR!\ui.vbs" (
    cscript //nologo "!BASEDIR!\ui.vbs" ask "%~1" "%~2" >nul 2>&1
    set "RC=!errorlevel!"
    if "!RC!"=="0" exit /b 0
    if "!RC!"=="1" exit /b 1
)
set /p "ANS=%~1 [Y/N]: "
if /i "!ANS!"=="Y" (exit /b 0)
exit /b 1