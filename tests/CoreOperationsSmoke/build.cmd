@echo off
setlocal
if not defined BDS set "BDS=C:\Program Files (x86)\Embarcadero\Studio\23.0"
call "%BDS%\bin\rsvars.bat"
if errorlevel 1 exit /b %errorlevel%
set "TargetPlatform=%~1"
if not defined TargetPlatform set "TargetPlatform=Win64"
pushd "%~dp0"
MSBuild CoreOperationsSmoke.dproj /t:Build /p:Config=Release /p:Platform=%TargetPlatform% /v:minimal /nologo
set "BuildResult=%errorlevel%"
popd
exit /b %BuildResult%
