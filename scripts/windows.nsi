Unicode true
Name "RaceItUp"
OutFile "..\dist\RaceItUp-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\RaceItUp"
RequestExecutionLevel user
SetCompressor /SOLID zlib
!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "StrFunc.nsh"
${StrRep}
Var updatePid
!define MUI_FINISHPAGE_RUN "$INSTDIR\RaceItUp.exe"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\RaceItUp"
Section
  SetOutPath "$INSTDIR"
  ${GetParameters} $0
  ; Godot quotes the whole /UPDATEPID=123 argument. GetOptions skips quoted switches.
  ${StrRep} $0 $0 '"' ''
  ${GetOptions} $0 "/UPDATEPID=" $updatePid
  StrCmp $updatePid "" installFiles
  StrCpy $0 $updatePid
  System::Call 'kernel32::OpenProcess(i 0x100000, i 0, i r0) p.r1'
  StrCmp $1 0 waitFailure
  ClearErrors
  FileOpen $2 "$INSTDIR\Data\Update\result.txt" w
  IfErrors waitFailure
  FileWrite $2 "ready"
  FileClose $2
  System::Call 'kernel32::WaitForSingleObject(p r1, i 60000) i.r3'
  System::Call 'kernel32::CloseHandle(p r1)'
  StrCmp $3 0 installFiles waitFailure
  waitFailure:
  Abort
  installFiles:
  ClearErrors
  File /oname=RaceItUp.new "..\dist\windows\RaceItUp.exe"
  IfErrors failure
  Delete "$INSTDIR\RaceItUp.old"
  IfFileExists "$INSTDIR\RaceItUp.exe" 0 install
  ClearErrors
  Rename "$INSTDIR\RaceItUp.exe" "$INSTDIR\RaceItUp.old"
  IfErrors failure
  install:
  ClearErrors
  SetOverwrite ifdiff
  File "..\dist\windows\fmod.dll"
  File "..\dist\windows\fmodstudio.dll"
  File "..\dist\windows\libGodotFmod.windows.template_release.x86_64.dll"
  IfErrors rollback
  SetOverwrite on
  Rename "$INSTDIR\RaceItUp.new" "$INSTDIR\RaceItUp.exe"
  IfErrors rollback
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  IfErrors rollback
  CreateShortcut "$SMPROGRAMS\RaceItUp.lnk" "$INSTDIR\RaceItUp.exe"
  WriteRegStr HKCU "${APPKEY}" "DisplayName" "RaceItUp"
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "0.8.2"
  WriteRegStr HKCU "${APPKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  Delete "$INSTDIR\RaceItUp.old"
  StrCmp $updatePid "" done
  Delete "$INSTDIR\Data\Update\result.txt"
  Exec '"$INSTDIR\RaceItUp.exe"'
  Goto done
  rollback:
  Delete "$INSTDIR\RaceItUp.exe"
  Rename "$INSTDIR\RaceItUp.old" "$INSTDIR\RaceItUp.exe"
  failure:
  Delete "$INSTDIR\RaceItUp.new"
  StrCmp $updatePid "" showError
  IfFileExists "$INSTDIR\RaceItUp.exe" 0 showError
  Exec '"$INSTDIR\RaceItUp.exe"'
  showError:
  MessageBox MB_ICONSTOP "Setup could not install RaceItUp. Close the game and check available space." /SD IDOK
  Abort
  done:
SectionEnd
Section "Uninstall"
  Delete "$INSTDIR\fmod.dll"
  Delete "$INSTDIR\fmodstudio.dll"
  Delete "$INSTDIR\libGodotFmod.windows.template_release.x86_64.dll"
  Delete "$SMPROGRAMS\RaceItUp.lnk"
  Delete "$INSTDIR\RaceItUp.exe"
  Delete "$INSTDIR\Uninstall.exe"
  DeleteRegKey HKCU "${APPKEY}"
  RMDir "$INSTDIR"
  MessageBox MB_YESNO|MB_DEFBUTTON2 "Also remove local cars, stamps, and records?" /SD IDNO IDNO keep
  Delete "$INSTDIR\Data\Posters\poster-??.jpg"
  RMDir "$INSTDIR\Data\Posters"
  Delete "$INSTDIR\Data\Sound\*.wav"
  RMDir "$INSTDIR\Data\Sound"
  Delete "$INSTDIR\Data\profile.json"
  Delete "$INSTDIR\Data\profile.json.bak"
  Delete "$INSTDIR\Data\profile.json.tmp"
  Delete "$INSTDIR\Data\Update\RaceItUp-Setup.exe"
  Delete "$INSTDIR\Data\Update\result.txt"
  RMDir "$INSTDIR\Data\Update"
  RMDir "$INSTDIR\Data"
  RMDir "$INSTDIR"
  Delete "$APPDATA\Godot\app_userdata\RaceItUp\profile.json"
  Delete "$APPDATA\Godot\app_userdata\RaceItUp\profile.json.bak"
  keep:
SectionEnd
