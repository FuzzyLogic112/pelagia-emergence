$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
New-Item -ItemType Directory -Force build/web | Out-Null
& ../output/emergence-sdk/python/ziglang/zig.exe c++ -std=c++20 -O3 -s -fno-exceptions -fno-rtti -target wasm32-wasi -mexec-model=reactor native/ocean.cpp native/wasm.cpp -o build/web/ocean.wasm
if($LASTEXITCODE){throw 'Wasm build failed'}

