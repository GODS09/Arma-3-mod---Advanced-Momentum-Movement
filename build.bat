@echo off
setlocal
pushd "%~dp0" || exit /b 1
where python.exe >nul 2>&1
if errorlevel 1 (
    py -3 -B -X utf8 tools\build.py %*
) else (
    python -B -X utf8 tools\build.py %*
)
set "result=%errorlevel%"
popd
exit /b %result%
