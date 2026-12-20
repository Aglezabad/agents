@echo off
setlocal enabledelayedexpansion

set "SCRIPT_DIR=%~dp0"
for %%I in ("%SCRIPT_DIR%..") do set "REPO_DIR=%%~fI"
set "COMMANDS_DIR=%REPO_DIR%\commands"

set "PROVIDER="
set "SKILLS_REL="
set "SKILLS_DIR="
set "LABEL="

:parse_args
if "%~1"=="" goto :done_parsing
if "%~1"=="--provider" (
    set "PROVIDER=%~2"
    shift
    shift
    goto :parse_args
)
if "%~1"=="-h" goto :show_help
if "%~1"=="--help" goto :show_help
echo Unknown option: %~1 >&2
echo Usage: %~nx0 --provider ^<github^|opencode^|cursor^|codex^|claude^> >&2
exit /b 1

:show_help
echo Usage: %~nx0 --provider ^<github^|opencode^|cursor^|codex^|claude^>
echo.
echo Providers:
echo   github   Generate GitHub Copilot skills in .github\skills\
echo   opencode Generate OpenCode skills in .opencode\skills\
echo   cursor   Generate Cursor skills in .cursor\skills\
echo   codex    Generate OpenAI Codex skills in .agents\skills\
echo   claude   Generate Claude Code skills in .claude\skills\
exit /b 0

:done_parsing
if "%PROVIDER%"=="" (
    echo Error: --provider is required >&2
    echo Usage: %~nx0 --provider ^<github^|opencode^|cursor^|codex^|claude^> >&2
    exit /b 1
)

if "%PROVIDER%"=="github" (
    set "SKILLS_REL=.github\skills"
    set "LABEL=GitHub Copilot"
)
if "%PROVIDER%"=="opencode" (
    set "SKILLS_REL=.opencode\skills"
    set "LABEL=OpenCode"
)
if "%PROVIDER%"=="cursor" (
    set "SKILLS_REL=.cursor\skills"
    set "LABEL=Cursor"
)
if "%PROVIDER%"=="codex" (
    set "SKILLS_REL=.agents\skills"
    set "LABEL=OpenAI Codex"
)
if "%PROVIDER%"=="claude" (
    set "SKILLS_REL=.claude\skills"
    set "LABEL=Claude Code"
)
if "%SKILLS_REL%"=="" (
    echo Error: unknown provider '%PROVIDER%' >&2
    echo Supported providers: github, opencode, cursor, codex, claude >&2
    exit /b 1
)

set "SKILLS_DIR=%REPO_DIR%\%SKILLS_REL%"

rem Clean only the target provider staging directory
if exist "%SKILLS_DIR%" rmdir /s /q "%SKILLS_DIR%"
mkdir "%SKILLS_DIR%"

if not exist "%COMMANDS_DIR%" (
    echo No commands directory found; generated 0 skills for %LABEL% ^(%SKILLS_REL%^)
    endlocal
    exit /b 0
)

set count=0
for /f "delims=" %%f in ('dir /b /a-d "%COMMANDS_DIR%\*.txt" 2^>nul') do (
    set "cmd_id="
    set "cmd_name="
    set "cmd_desc="
    set "cmd_hint="
    set "in_meta=0"

    rem Pass 1: metadata is the lines before the first blank line
    for /f "usebackq delims=" %%a in (`findstr /n "^" "%COMMANDS_DIR%\%%f"`) do (
        set "line=%%a"
        set "line=!line:*:=!"
        if "!in_meta!"=="0" (
            if "!line!"=="" (
                set "in_meta=1"
            ) else (
                if "!line:~0,3!"=="ID:" set "cmd_id=!line:~4!"
                if "!line:~0,5!"=="NAME:" set "cmd_name=!line:~6!"
                if "!line:~0,12!"=="DESCRIPTION:" set "cmd_desc=!line:~13!"
                if "!line:~0,14!"=="ARGUMENT-HINT:" set "cmd_hint=!line:~15!"
            )
        )
    )

    if "!cmd_id!"=="" (
        echo Warning: skipping %%f ^(missing ID or DESCRIPTION^) >&2
    ) else (
        if "!cmd_desc!"=="" (
            echo Warning: skipping %%f ^(missing ID or DESCRIPTION^) >&2
        ) else (
            if "!cmd_name!"=="" set "cmd_name=!cmd_id!"

            call :slugify "!cmd_id!"
            set "slug=!slug_out!"

            set "slug_bad=0"
            if "!slug!"=="" set "slug_bad=1"
            if "!slug:~0,1!"=="-" set "slug_bad=1"
            if "!slug:~-1!"=="-" set "slug_bad=1"
            if not "!slug:--=!"=="!slug!" set "slug_bad=1"
            echo !slug! | findstr /r "^[a-z0-9][a-z0-9-]*$" >nul
            if errorlevel 1 set "slug_bad=1"
            if "!slug_bad!"=="0" (
                call :strlen "!slug!"
                if !str_len! GTR 64 set "slug_bad=1"
            )
            if "!slug_bad!"=="1" (
                echo Error: %%f has invalid command ID '!cmd_id!'; expected a lowercase kebab-case slug up to 64 characters >&2
                exit /b 1
            )

            if exist "%SKILLS_DIR%\!slug!\SKILL.md" (
                echo Error: %%f maps to already generated %SKILLS_REL%\!slug!\SKILL.md ^(duplicate slug '!slug!'^) >&2
                exit /b 1
            )

            set "desc_esc=!cmd_desc!"
            set "desc_esc=!desc_esc:\=\\!"
            set "desc_esc=!desc_esc:"=\"!"
            set "hint_esc="
            if defined cmd_hint (
                set "hint_esc=!cmd_hint!"
                set "hint_esc=!hint_esc:\=\\!"
                set "hint_esc=!hint_esc:"=\"!"
            )

            mkdir "%SKILLS_DIR%\!slug!"
            > "%SKILLS_DIR%\!slug!\SKILL.md" (
                echo ---
                echo name: !slug!
                echo description: "!desc_esc!"
                if defined hint_esc echo argument-hint: "!hint_esc!"
                echo ---
                echo.
                echo # !cmd_name!
                echo.
            )

            rem Pass 2: stream the body after the first blank line
            set "in_body=0"
            set "body_seen=0"
            for /f "usebackq delims=" %%a in (`findstr /n "^" "%COMMANDS_DIR%\%%f"`) do (
                set "line=%%a"
                set "line=!line:*:=!"
                if "!in_body!"=="0" (
                    if "!line!"=="" set "in_body=1"
                ) else (
                    if "!line!"=="" (
                        >> "%SKILLS_DIR%\!slug!\SKILL.md" echo.
                    ) else (
                        >> "%SKILLS_DIR%\!slug!\SKILL.md" echo:!line!
                        set "body_seen=1"
                    )
                )
            )
            if "!body_seen!"=="0" (
                echo Error: %%f has no body after metadata >&2
                exit /b 1
            )

            set /a count+=1
            echo   Generated: !slug!
        )
    )
)

echo Generated %count% skills for %LABEL% ^(%SKILLS_REL%^)
endlocal
exit /b 0

:slugify
set "slug_src=%~1"
set "slug_out="
:slugify_loop
if not defined slug_src goto :slugify_done
set "slug_ch=!slug_src:~0,1!"
set "slug_src=!slug_src:~1!"
set "slug_lower="
for %%l in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do (
    if /i "!slug_ch!"=="%%l" set "slug_lower=%%l"
)
if defined slug_lower set "slug_ch=!slug_lower!"
if "!slug_ch!"=="_" set "slug_ch=-"
set "slug_out=!slug_out!!slug_ch!"
goto :slugify_loop
:slugify_done
goto :eof

:strlen
set "str_src=%~1"
set "str_len=0"
:strlen_loop
if not defined str_src goto :strlen_done
set "str_src=!str_src:~1!"
set /a str_len+=1
goto :strlen_loop
:strlen_done
goto :eof
