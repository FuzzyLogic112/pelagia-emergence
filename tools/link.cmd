@echo off
cd /d "%~dp0.."
call "%~dp0msvc.cmd" || exit /b 1
set SDK=..\output\emergence-sdk\godot-cpp
cl /nologo /LD /O2 /EHsc /std:c++20 /Zc:__cplusplus /fp:precise /MT /DTYPED_METHOD_BIND /DGDEXTENSION /DTHREADS_ENABLED /DNDEBUG /I%SDK%\include /I%SDK%\gen\include /I%SDK%\gdextension /Fo:build\ /Fe:game\bin\pelagia.dll native\bridge.cpp native\ocean.cpp %SDK%\bin\libgodot-cpp.windows.template_release.x86_64.lib /link /implib:build\pelagia.lib


