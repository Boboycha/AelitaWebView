@echo off
setlocal
if not defined BDS set "BDS=C:\Program Files (x86)\Embarcadero\Studio\23.0"
call "%BDS%\bin\rsvars.bat"
if errorlevel 1 exit /b %errorlevel%
pushd "%~dp0"
MSBuild WebKitLifecycleSmoke.dproj /t:Build /p:Config=Release /p:Platform=Linux64 /v:minimal /nologo
set "BuildResult=%errorlevel%"
popd
exit /b %BuildResult%
