; XENON UNIT CONVERTER — Inno Setup kurulum betiği (yönetici izni gerekmez)
#define AppVersion GetEnv("XENON_VERSION")
#if AppVersion == ""
  #define AppVersion "1.0.0"
#endif
#define AppBuild GetEnv("XENON_BUILD")
#if AppBuild == ""
  #define AppBuild "0"
#endif

[Setup]
AppId={{9B3E5A71-2C4D-4F8A-B7E1-5D0C6A2F9E34}
AppName=Xenon Unit Converter
AppVersion={#AppVersion} (derleme {#AppBuild})
AppVerName=Xenon Unit Converter {#AppVersion} (derleme {#AppBuild})
VersionInfoVersion={#AppVersion}.{#AppBuild}
AppPublisher=uguracikel.com.tr
AppPublisherURL=https://uguracikel.com.tr
AppComments=Tüm Birimler Tek Uygulamada.
DefaultDirName={localappdata}\Programs\XenonUnitConverter
DefaultGroupName=Xenon Unit Converter
PrivilegesRequired=lowest
OutputDir=..\dist
OutputBaseFilename=XenonUnitConverter-Kurulum-{#AppVersion}-build{#AppBuild}
SetupIconFile=icons\app_icon.ico
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\XenonUnitConverter.exe
UninstallDisplayName=Xenon Unit Converter
WizardStyle=modern
CloseApplications=yes

[Languages]
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Masaüstü kısayolu oluştur"; GroupDescription: "Kısayollar:"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
Source: "..\docs\KULLANIM_KILAVUZU.md"; DestDir: "{app}"; DestName: "Kullanim_Kilavuzu.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\Xenon Unit Converter"; Filename: "{app}\XenonUnitConverter.exe"
Name: "{group}\Kullanım Kılavuzu"; Filename: "{app}\Kullanim_Kilavuzu.txt"
Name: "{group}\Kaldır"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Xenon Unit Converter"; Filename: "{app}\XenonUnitConverter.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\XenonUnitConverter.exe"; Description: "Xenon Unit Converter'ı başlat"; Flags: nowait postinstall skipifsilent
