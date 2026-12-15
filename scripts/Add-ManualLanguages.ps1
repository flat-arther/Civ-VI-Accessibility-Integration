param([Parameter(Mandatory)][string]$StagingRoot)

$ErrorActionPreference = 'Stop'
$core = Join-Path $PSScriptRoot '../installer/Core'
$destination = Join-Path $StagingRoot 'Optional/Czech'
New-Item -ItemType Directory -Path $destination -Force | Out-Null

# Match UnofficialLanguages.Block even when Git checks out LF on the runner.
$base = [IO.File]::ReadAllText((Join-Path $core 'LocalizationDatabase_Base.sql'))
$sql = [IO.File]::ReadAllText((Join-Path $core 'languages.sql')).Trim()
if ($base.Contains('cs_CZ') -or !$sql.Contains("'cs_CZ'")) {
    throw 'Unexpected Czech registration data in the release inputs.'
}
$content = @(
    $base
    '-- BEGIN CAI cs_CZ registration'
    $sql
    '-- END CAI cs_CZ registration'
    ''
) -join "`n"
$path = Join-Path $destination 'LocalizationDatabase_Data.sql'
[IO.File]::WriteAllText($path, ($content -replace '\r?\n', "`r`n"), [Text.UTF8Encoding]::new($false))
