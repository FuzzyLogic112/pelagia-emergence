@echo off
cd /d "%~dp0.."
if not exist build mkdir build
call "%~dp0msvc.cmd" || exit /b 1
cl /nologo /std:c++20 /O2 /EHsc /fp:precise /MT /Fe:build\verify.exe /Fo:build\ native\ocean.cpp native\verify.cpp || exit /b 1
build\verify.exe
