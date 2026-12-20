@echo off
setlocal
pushd "%~dp0.."
set "FS_TEST_PYTHON=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
set "FS_RUN="
if exist "%FS_TEST_PYTHON%" set "FS_RUN="%FS_TEST_PYTHON%""
if not defined FS_RUN where python >nul 2>&1 && set "FS_RUN=python"
if not defined FS_RUN where py >nul 2>&1 && set "FS_RUN=py -3"
if not defined FS_RUN (
    echo Python 3 was not found. Install it from python.org, or open this project in Codex.
    if not "%~1"=="--no-pause" pause
    popd
    exit /b 1
)
echo Testing ForeverSuite without starting World of Warcraft...
%FS_RUN% "work\build_github_release.py" --check
if not "%ERRORLEVEL%"=="0" goto :failed
%FS_RUN% "work\check_release_pipeline.py"
if not "%ERRORLEVEL%"=="0" goto :failed
%FS_RUN% "work\check_removed_features.py" --strict
if not "%ERRORLEVEL%"=="0" goto :failed
%FS_RUN% "work\check_vendor.py"
:failed
set "FS_TEST_RESULT=%ERRORLEVEL%"
echo.
if "%FS_TEST_RESULT%"=="0" (
    echo All offline checks passed.
) else (
    echo Offline checks failed. Share the error above when reporting the issue.
)
echo Actual game rendering and secure hardware actions still need an in-game check.
if not "%~1"=="--no-pause" pause
popd
exit /b %FS_TEST_RESULT%
