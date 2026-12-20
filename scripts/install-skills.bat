@echo off
setlocal

set "SCRIPT_DIR=%~dp0"
for %%I in ("%SCRIPT_DIR%..") do set "REPO_DIR=%%~fI"

set "PROVIDER="
set "SKILLS_REL="
set "TARGET_DIR="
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
echo   github   Generate .github\skills\ and install to %%USERPROFILE%%\.copilot\skills\
echo   opencode Generate .opencode\skills\ and install to %%USERPROFILE%%\.config\opencode\skills\
echo   cursor   Generate .cursor\skills\ and install to %%USERPROFILE%%\.cursor\skills\
echo   codex    Generate .agents\skills\ and install to %%USERPROFILE%%\.agents\skills\
echo   claude   Generate .claude\skills\ and install to %%USERPROFILE%%\.claude\skills\
exit /b 0

:done_parsing
if "%PROVIDER%"=="" (
    echo Error: --provider is required >&2
    echo Usage: %~nx0 --provider ^<github^|opencode^|cursor^|codex^|claude^> >&2
    exit /b 1
)

if "%PROVIDER%"=="github" (
    set "SKILLS_REL=.github\skills"
    set "TARGET_DIR=%USERPROFILE%\.copilot\skills"
    set "LABEL=GitHub Copilot"
)
if "%PROVIDER%"=="opencode" (
    set "SKILLS_REL=.opencode\skills"
    set "TARGET_DIR=%USERPROFILE%\.config\opencode\skills"
    set "LABEL=OpenCode"
)
if "%PROVIDER%"=="cursor" (
    set "SKILLS_REL=.cursor\skills"
    set "TARGET_DIR=%USERPROFILE%\.cursor\skills"
    set "LABEL=Cursor"
)
if "%PROVIDER%"=="codex" (
    set "SKILLS_REL=.agents\skills"
    set "TARGET_DIR=%USERPROFILE%\.agents\skills"
    set "LABEL=OpenAI Codex"
)
if "%PROVIDER%"=="claude" (
    set "SKILLS_REL=.claude\skills"
    set "TARGET_DIR=%USERPROFILE%\.claude\skills"
    set "LABEL=Claude Code"
)
if "%SKILLS_REL%"=="" (
    echo Error: unknown provider '%PROVIDER%' >&2
    echo Supported providers: github, opencode, cursor, codex, claude >&2
    exit /b 1
)

echo Running skill generator for provider: %PROVIDER%...
call "%SCRIPT_DIR%generate-skills.bat" --provider %PROVIDER%
if errorlevel 1 exit /b 1

if not exist "%TARGET_DIR%" (
    echo Creating target directory: %TARGET_DIR%
    mkdir "%TARGET_DIR%"
)

echo Installing skills to %TARGET_DIR%...
set count=0
if exist "%REPO_DIR%\%SKILLS_REL%" (
    for /d %%d in ("%REPO_DIR%\%SKILLS_REL%\*") do (
        if exist "%%d\SKILL.md" (
            xcopy /E /I /Y "%%d" "%TARGET_DIR%\%%~nxd" >nul
            if errorlevel 1 (
                echo Error: failed to copy skill %%~nxd >&2
                exit /b 1
            )
            echo   Installed: %%~nxd
            set /a count+=1
        )
    )
)

echo Done. Installed %count% skills globally for %LABEL%.
endlocal
