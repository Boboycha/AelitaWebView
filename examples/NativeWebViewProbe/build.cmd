@echo off
setlocal
if not defined BDS set "BDS=C:\Program Files (x86)\Embarcadero\Studio\23.0"
set "BuildPlatform=%~1"
if not defined BuildPlatform set "BuildPlatform=Win64"
call "%BDS%\bin\rsvars.bat"
if errorlevel 1 exit /b %errorlevel%
pushd "%~dp0"
MSBuild NativeWebViewProbe.dproj /t:Build /p:Config=Release /p:Platform=%BuildPlatform% /v:minimal /nologo
set "BuildResult=%errorlevel%"
popd
exit /b %BuildResult%
