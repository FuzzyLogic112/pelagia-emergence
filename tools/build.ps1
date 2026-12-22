$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$g=(Resolve-Path '../output/godot48/Godot_v4.8-stable_win64_console.exe').Path
if(Test-Path '../output/godot48/font.ttf'){
 python tools/font.py
 if($LASTEXITCODE){throw 'font failed'}
}
if(!(Test-Path game/bin/pelagia.dll)){& ./tools/native.ps1}
if(!(Test-Path build/web/ocean.wasm)){& ./tools/wasm.ps1}
New-Item -ItemType Directory -Force build/windows,build/web,build/web_source,docs | Out-Null
foreach($platform in @("Windows","Web")){
 $dir="game"
 if($platform -eq "Web"){
  $dir="build/web_source"
  Get-ChildItem game -File | Where-Object Extension -in '.gd','.tscn','.godot','.gdshader','.glb','.ttf','.png','.txt' | Copy-Item -Destination $dir
  (Get-Content game/export_presets.cfg -Raw).Replace('../../output','../../../output').Replace('../build/web/','../web/') | Set-Content "$dir/export_presets.cfg"
 }
 & $g --headless --path $dir --import *> "docs/import$platform.log"
 if($LASTEXITCODE -or (Select-String "SCRIPT ERROR|^ERROR:" "docs/import$platform.log")){throw "$platform import failed"}
 & $g --headless --path $dir --export-release $platform *> "docs/$platform.log"
 if($LASTEXITCODE -or (Select-String 'SCRIPT ERROR|^ERROR:' "docs/$platform.log")){throw "$platform failed"}
 Get-Content "docs/$platform.log" | Select-String 'ERROR|Failed|WARNING' | Select-Object -First 7
}
Copy-Item tools/runtime.js build/web/runtime.js
$html=Get-Content build/web/index.html -Raw
$html=$html.Replace('<script src="index.js">','<script src="runtime.js"></script><script src="index.js">').Replace('engine.startGame({','window.oceanReady.then(() => engine.startGame({').Replace('}).then(() => {' + "`n" + "`t`t`tsetStatusMode","})).then(() => {`n`t`t`tsetStatusMode")
if(!$html.Contains('})).then(() => {')){throw "Browser bootstrap failed"}
$html | Set-Content build/web/index.html -Encoding utf8
Copy-Item game/*.txt build/windows
Copy-Item game/*.txt build/web
foreach($dir in 'build/windows','build/web'){
 Copy-Item README.md,LICENSE,NOTICE.md -Destination $dir
}
python tools/app.py
if($LASTEXITCODE){throw "PWA preparation failed"}
Get-ChildItem build/windows,build/web | Format-Table Name,Length
