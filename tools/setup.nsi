Unicode true
!include "MUI2.nsh"
!include "x64.nsh"
Name "涌现 · 数字生命"
OutFile "..\build\release\Emergence-1.0.0-Windows-x64-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Pelagia Emergence"
RequestExecutionLevel user
SetCompressor /SOLID zlib
VIProductVersion "1.0.0.0"
VIAddVersionKey "ProductName" "Pelagia Emergence"
VIAddVersionKey "FileDescription" "涌现 · 数字生命 安装程序"
VIAddVersionKey "LegalCopyright" "2026 FuzzyLogic112 and contributors"
VIAddVersionKey "FileVersion" "1.0.0"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\PelagiaEmergence"
!define MUI_WELCOMEPAGE_TITLE "安装《涌现》 1.0"
!define MUI_WELCOMEPAGE_TEXT "从一粒浮游生物到一座王城。$\r$\n$\r$\n安装到当前用户账户。更新前请退出游戏，安装和卸载均保留存档。"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\Emergence.exe"
!define MUI_FINISHPAGE_RUN_NOTCHECKED
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"
Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "需要 64 位 Windows。"
    Abort
  ${EndIf}
FunctionEnd
Section "Game"
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  !include "..\build\install-files.nsh"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\涌现 · 数字生命.lnk" "$INSTDIR\Emergence.exe" "" "$INSTDIR\crest.ico"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "涌现 · 数字生命"
  WriteRegStr HKCU "${UNKEY}" "Publisher" "FuzzyLogic112"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "1.0.0"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\crest.ico"
  WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
SectionEnd
Section "Uninstall"
  SetShellVarContext current
  !include "..\build\uninstall-files.nsh"
  Delete "$SMPROGRAMS\涌现 · 数字生命.lnk"
  DeleteRegKey HKCU "${UNKEY}"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd
