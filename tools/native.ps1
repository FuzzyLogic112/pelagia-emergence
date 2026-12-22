$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$env:PYTHONPATH=(Resolve-Path ../output/emergence-sdk/python).Path
$profileFile=(Resolve-Path profile.json).Path
New-Item -ItemType Directory -Force build,game/bin | Out-Null
Push-Location ../output/emergence-sdk/godot-cpp
try {
 python -m SCons -j8 target=template_release api_version=4.8 build_profile="$profileFile"
 if($LASTEXITCODE){throw 'godot-cpp failed'}
} finally { Pop-Location }
& tools/link.cmd
if($LASTEXITCODE){throw 'link failed'}
