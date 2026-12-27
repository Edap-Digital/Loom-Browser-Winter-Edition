; =============================================================================
; Loom Browser — Winter Edition 2026 Windows Installer Script (Inno Setup 6)
; by Edap Digital
; =============================================================================

#ifndef AppVersion
  #define AppVersion "2026.1"
#endif
#ifndef StageDir
  #define StageDir "..\releases\_stage-win64"
#endif
#ifndef OutputDir
  #define OutputDir "..\releases"
#endif
#ifndef ExeName
  #define ExeName "loom.exe"
#endif

#define AppName "Loom Browser Winter Edition"
#define AppPublisher "Edap Digital"
#define AppURL "https://github.com/Edap-Digital/loom-browser"

[Setup]
AppId={{A7F2C91E-4D8B-4E32-9B10-20261225F001}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}
AppUpdatesURL={#AppURL}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
AllowNoIcons=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog commandline
OutputDir={#OutputDir}
OutputBaseFilename=Loom-Browser-Winter-Edition-2026-win64-setup
SetupIconFile={#StageDir}\loom\icons\loom.ico
UninstallDisplayIcon={app}\icons\loom.ico
UninstallDisplayName={#AppName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes
ChangesAssociations=yes
CloseApplications=yes
RestartApplications=yes

[Languages]
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
turkish.DesktopIcon=Masaüstüne Loom Browser Winter Edition kısayolu oluştur
english.DesktopIcon=Create a Desktop shortcut for Loom Browser Winter Edition
turkish.LaunchAfter=Loom Browser Winter Edition'ı şimdi başlat
english.LaunchAfter=Launch Loom Browser Winter Edition now

[Tasks]
Name: "desktopicon"; Description: "{cm:DesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#StageDir}\loom\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#ExeName}"; Parameters: "-no-remote -purgecaches"; IconFilename: "{app}\icons\loom.ico"; Comment: "Loom Browser — Winter Edition 2026 by Edap Digital"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#ExeName}"; Parameters: "-no-remote -purgecaches"; IconFilename: "{app}\icons\loom.ico"; Comment: "Loom Browser — Winter Edition 2026 by Edap Digital"; Tasks: desktopicon

[Registry]
Root: HKA; Subkey: "Software\Clients\StartMenuInternet\LoomBrowserWinter"; ValueType: string; ValueName: ""; ValueData: "{#AppName}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Clients\StartMenuInternet\LoomBrowserWinter\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\icons\loom.ico,0"
Root: HKA; Subkey: "Software\Clients\StartMenuInternet\LoomBrowserWinter\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#ExeName}"""
Root: HKA; Subkey: "Software\Clients\StartMenuInternet\LoomBrowserWinter\Capabilities"; ValueType: string; ValueName: "ApplicationName"; ValueData: "{#AppName}"
Root: HKA; Subkey: "Software\Clients\StartMenuInternet\LoomBrowserWinter\Capabilities"; ValueType: string; ValueName: "ApplicationDescription"; ValueData: "Handcrafted seasonal Winter Edition of Loom Browser by Edap Digital"
Root: HKA; Subkey: "Software\Clients\StartMenuInternet\LoomBrowserWinter\Capabilities"; ValueType: string; ValueName: "ApplicationIcon"; ValueData: "{app}\icons\loom.ico,0"

[Run]
Filename: "{app}\{#ExeName}"; Parameters: "-no-remote -purgecaches"; Description: "{cm:LaunchAfter}"; Flags: nowait postinstall skipifsilent
