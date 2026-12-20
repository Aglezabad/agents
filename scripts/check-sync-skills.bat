@echo off
setlocal enabledelayedexpansion

set "SCRIPT_DIR=%~dp0"
for %%I in ("%SCRIPT_DIR%..") do set "REPO_DIR=%%~fI"
set "TEMP_DIR=%TEMP%\agents-plus-skills-sync-%RANDOM%-%RANDOM%"

set "PROVIDER="
set "SKILLS_REL="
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
echo   github   Check GitHub Copilot skills (.github\skills\)
echo   opencode Check OpenCode skills (.opencode\skills\)
echo   cursor   Check Cursor skills (.cursor\skills\)
echo   codex    Check OpenAI Codex skills (.agents\skills\)
echo   claude   Check Claude Code skills (.claude\skills\)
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

set "STAGING_DIR=%REPO_DIR%\%SKILLS_REL%"
set "SAVED_DIR=%TEMP_DIR%\%SKILLS_REL%"

mkdir "%SAVED_DIR%" 2>nul
if exist "%STAGING_DIR%" (
    xcopy /E /I /Y /Q "%STAGING_DIR%" "%SAVED_DIR%" >nul
)

echo Regenerating fresh skills...
call "%SCRIPT_DIR%generate-skills.bat" --provider %PROVIDER% >nul
if errorlevel 1 (
    echo Error: skill generation failed. >&2
    rmdir /s /q "%TEMP_DIR%" 2>nul
    exit /b 1
)

set DIFF_FOUND=0

rem Compare previously generated skills against freshly generated ones
for /d %%d in ("%SAVED_DIR%\*") do (
    if exist "%%d\SKILL.md" (
        set "slug=%%~nxd"
        if not exist "%STAGING_DIR%\!slug!\SKILL.md" (
            echo MISMATCH: %SKILLS_REL%\!slug! ^(skill directory removed^)
            set DIFF_FOUND=1
        ) else (
            fc /b "%%d\SKILL.md" "%STAGING_DIR%\!slug!\SKILL.md" >nul
            if errorlevel 1 (
                echo MISMATCH: %SKILLS_REL%\!slug!\SKILL.md
                set DIFF_FOUND=1
            )
        )
    )
)
for /d %%d in ("%STAGING_DIR%\*") do (
    if exist "%%d\SKILL.md" (
        set "slug=%%~nxd"
        if not exist "%SAVED_DIR%\!slug!\SKILL.md" (
            echo MISMATCH: %SKILLS_REL%\!slug! ^(new skill directory^)
            set DIFF_FOUND=1
        )
    )
)

rmdir /s /q "%TEMP_DIR%" 2>nul

if %DIFF_FOUND% equ 1 (
    echo.
    echo Error: generated skills are out of sync with commands\. Run scripts\generate-skills.bat to fix. >&2
    exit /b 1
) else (
    echo All generated skills for %LABEL% are in sync with commands\.
    exit /b 0
)
endlocal
