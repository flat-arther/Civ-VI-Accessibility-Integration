<#
.SYNOPSIS
    Registers or unregisters Czech (cs_CZ) in Civilization VI's game-level
    Assets/Text/LocalizationDatabase_Data.sql file.

.DESCRIPTION
    Civilization VI does not ship Czech as an official language. This script
    adds a reversible, marker-delimited Czech (cs_CZ) registration block to
    Base\Assets\Text\LocalizationDatabase_Data.sql modeled on Polish (pl_PL),
    using English (en_US) as the fallback text language and default audio
    language, and Czech's 3-form plural rule (PluralRule = 9).

    Running with -Action Unregister cleanly removes the block so the game file
    returns to its original state. A one-time backup (*.cai-backup) is also
    created before the first modification.

    Note: If Civilization VI is installed under Program Files, run PowerShell
    as Administrator. Re-run after game updates or Steam file verification.

.PARAMETER Action
    Register (default), Unregister, or Status.

.PARAMETER GamePath
    Path to the Sid Meier's Civilization VI installation directory (containing
    Base\Assets\Text\LocalizationDatabase_Data.sql). Auto-detected from Steam
    and common install paths when omitted.

.PARAMETER SqlPath
    Direct path to LocalizationDatabase_Data.sql. Overrides -GamePath and
    auto-detection.

.EXAMPLE
    .\scripts\Register-CzechLanguage.ps1

.EXAMPLE
    .\scripts\Register-CzechLanguage.ps1 -Action Unregister

.EXAMPLE
    .\scripts\Register-CzechLanguage.ps1 -SqlPath "D:\Games\Civ6\Base\Assets\Text\LocalizationDatabase_Data.sql" -Action Status
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('Register', 'Unregister', 'Status')]
    [string]$Action = 'Register',

    [string]$GamePath,

    [string]$SqlPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$BeginMarker = '-- BEGIN CAI cs_CZ registration'
$EndMarker   = '-- END CAI cs_CZ registration'

$CzechSqlLines = @(
    $BeginMarker
    'INSERT INTO "Languages" VALUES(''cs_CZ'',''Čeština'',null,9,1);'
    'INSERT INTO "DefaultAudioLanguages" VALUES(''cs_CZ'',''English(US)'');'
    'INSERT INTO "SteamLanguages" VALUES(''czech'',''cs_CZ'');'
    'INSERT INTO "EpicLanguages" VALUES(''cs'',''cs_CZ'');'
    'INSERT INTO "EpicLanguages" VALUES(''cs-CZ'',''cs_CZ'');'
    'INSERT INTO "LanguagePriorities" VALUES(''cs_CZ'',''cs_CZ'',100);'
    'INSERT INTO "LanguagePriorities" VALUES(''cs_CZ'',''en_US'',50);'
    'INSERT INTO "FontStyleSheets" VALUES(''cs_CZ'',''Civ6_FontStyles_EFIGS.xml'', null, ''MinionPro-Medium.otf'');'
    $EndMarker
)

function Resolve-Civ6SqlPath {
    param(
        [string]$ExplicitSqlPath,
        [string]$ExplicitGamePath
    )

    if ($ExplicitSqlPath) {
        if (-not (Test-Path -LiteralPath $ExplicitSqlPath -PathType Leaf)) {
            throw "LocalizationDatabase_Data.sql not found at: $ExplicitSqlPath"
        }
        return (Resolve-Path -LiteralPath $ExplicitSqlPath).Path
    }

    $candidates = New-Object System.Collections.Generic.List[string]

    if ($ExplicitGamePath) {
        $candidates.Add((Join-Path $ExplicitGamePath 'Base\Assets\Text\LocalizationDatabase_Data.sql'))
        $candidates.Add((Join-Path $ExplicitGamePath 'Assets\Text\LocalizationDatabase_Data.sql'))
    } else {
        $steamRoots = New-Object System.Collections.Generic.List[string]
        foreach ($regPath in @(
            'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam',
            'HKLM:\SOFTWARE\Valve\Steam',
            'HKCU:\Software\Valve\Steam'
        )) {
            if (Test-Path $regPath) {
                $props = Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue
                foreach ($propName in @('InstallPath', 'SteamPath')) {
                    if ($props.PSObject.Properties.Name -contains $propName) {
                        $val = [string]$props.$propName
                        if ($val -and -not $steamRoots.Contains($val)) {
                            $steamRoots.Add($val)
                        }
                    }
                }
            }
        }

        $libraryRoots = New-Object System.Collections.Generic.List[string]
        foreach ($root in $steamRoots) {
            if (-not $libraryRoots.Contains($root)) {
                $libraryRoots.Add($root)
            }
            $vdfPath = Join-Path $root 'steamapps\libraryfolders.vdf'
            if (Test-Path -LiteralPath $vdfPath -PathType Leaf) {
                $vdfText = Get-Content -LiteralPath $vdfPath -Raw -Encoding UTF8
                foreach ($m in [regex]::Matches($vdfText, '"path"\s+"([^"]+)"')) {
                    $libPath = $m.Groups[1].Value -replace '\\\\', '\'
                    if ($libPath -and -not $libraryRoots.Contains($libPath)) {
                        $libraryRoots.Add($libPath)
                    }
                }
            }
        }

        $gameFolderNames = @(
            "Sid Meier's Civilization VI",
            'Sid-Meiers-Civilization-VI',
            'SidMeiersCivilizationVI'
        )
        foreach ($lib in $libraryRoots) {
            foreach ($folder in $gameFolderNames) {
                $candidates.Add((Join-Path $lib "steamapps\common\$folder\Base\Assets\Text\LocalizationDatabase_Data.sql"))
            }
        }

        foreach ($commonBase in @(
            'C:\Program Files (x86)\Steam\steamapps\common',
            'C:\Program Files\Epic Games',
            'C:\Program Files (x86)\Epic Games',
            'C:\GOG Games'
        )) {
            foreach ($folder in $gameFolderNames) {
                $candidates.Add((Join-Path $commonBase "$folder\Base\Assets\Text\LocalizationDatabase_Data.sql"))
            }
        }
    }

    foreach ($cand in $candidates) {
        if (Test-Path -LiteralPath $cand -PathType Leaf) {
            return (Resolve-Path -LiteralPath $cand).Path
        }
    }

    throw "Could not find Civilization VI's Base\Assets\Text\LocalizationDatabase_Data.sql. Pass -GamePath <Civ6InstallDir> or -SqlPath <PathToSql>."
}

function Get-LineEnding {
    param([string]$Text)
    if ($Text -match "`r`n") {
        return "`r`n"
    }
    return "`n"
}

function Write-Utf8NoBom {
    param(
        [string]$Path,
        [string]$Content
    )
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

$targetSql = Resolve-Civ6SqlPath -ExplicitSqlPath $SqlPath -ExplicitGamePath $GamePath
$backupPath = "$targetSql.cai-backup"
$rawContent = [System.IO.File]::ReadAllText($targetSql, [System.Text.Encoding]::UTF8)
$newline = Get-LineEnding -Text $rawContent

# Strip only the single line break that Register inserted directly before the block,
# preserving any pre-existing trailing newline at the end of the original file.
$markerPattern = "(?:\r?\n)" + [regex]::Escape($BeginMarker) + "[\s\S]*?" + [regex]::Escape($EndMarker)
$hasCaiBlock = [regex]::IsMatch($rawContent, [regex]::Escape($BeginMarker))
$hasAnyCzech = [regex]::IsMatch($rawContent, "'cs_CZ'")

if ($Action -eq 'Status') {
    Write-Host "Target SQL : $targetSql"
    Write-Host "Backup     : $(if (Test-Path -LiteralPath $backupPath) { $backupPath } else { 'none' })"
    if ($hasCaiBlock) {
        Write-Host 'Status     : Registered (CAI cs_CZ block present)'
    } elseif ($hasAnyCzech) {
        Write-Host 'Status     : Custom cs_CZ entry present (not managed by CAI)'
    } else {
        Write-Host 'Status     : Not registered'
    }
    exit 0
}

if ($Action -eq 'Register') {
    if ($hasAnyCzech -and -not $hasCaiBlock) {
        throw "A non-CAI 'cs_CZ' registration already exists in $targetSql. Aborting to avoid duplicate rows."
    }

    $blockText = ($CzechSqlLines -join $newline)
    if ($hasCaiBlock) {
        $stripped = [regex]::Replace($rawContent, $markerPattern, '')
        $newContent = $stripped + $newline + $blockText
        $verb = 'Update CAI cs_CZ registration block'
    } else {
        $newContent = $rawContent + $newline + $blockText
        $verb = 'Register Czech (cs_CZ) language'
    }

    if ($PSCmdlet.ShouldProcess($targetSql, $verb)) {
        if (-not (Test-Path -LiteralPath $backupPath -PathType Leaf)) {
            Copy-Item -LiteralPath $targetSql -Destination $backupPath
            Write-Host "Created backup: $backupPath"
        }
        Write-Utf8NoBom -Path $targetSql -Content $newContent
        Write-Host "Registered Czech (cs_CZ) in: $targetSql"
    }
    exit 0
}

if ($Action -eq 'Unregister') {
    if (-not $hasCaiBlock) {
        Write-Host "CAI cs_CZ registration block is not present in: $targetSql"
        exit 0
    }

    $newContent = [regex]::Replace($rawContent, $markerPattern, '')
    if ($PSCmdlet.ShouldProcess($targetSql, 'Remove CAI cs_CZ registration block')) {
        Write-Utf8NoBom -Path $targetSql -Content $newContent
        Write-Host "Removed Czech (cs_CZ) registration from: $targetSql"
    }
    exit 0
}
