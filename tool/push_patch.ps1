param(
    [string]$Message = "Verbesserungen und neue Inhalte"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

$Flutter = "C:\Users\plast\flutter\bin\flutter.bat"
$Shorebird = "$env:USERPROFILE\.shorebird\bin\shorebird.bat"
if (-not (Test-Path $Shorebird)) {
    throw "Shorebird CLI nicht gefunden unter $Shorebird"
}

Write-Host "==> flutter analyze" -ForegroundColor Cyan
& $Flutter analyze
if ($LASTEXITCODE -ne 0) { throw "flutter analyze fehlgeschlagen!" }

Write-Host "==> flutter test" -ForegroundColor Cyan
& $Flutter test
if ($LASTEXITCODE -ne 0) { throw "flutter test fehlgeschlagen!" }

# Commit & push Dart changes safely
$Secrets = git status --porcelain | Select-String -Pattern "key\.properties|\.jks|\.keystore"
if ($Secrets) {
    throw "SICHERHEITSSTOPP: Keystore oder key.properties wuerden committed werden!"
}
$Status = git status --porcelain
if ($Status) {
    git add -A
    $SecretsAfter = git diff --cached --name-only | Select-String -Pattern "key\.properties|\.jks|\.keystore"
    if ($SecretsAfter) {
        git reset HEAD
        throw "SICHERHEITSSTOPP: Keystore oder key.properties waren gestaged!"
    }
    git commit -m "Patch: $Message"
    git push origin main
    if ($LASTEXITCODE -ne 0) { throw "git push fehlgeschlagen!" }
}

Write-Host "==> shorebird patch android" -ForegroundColor Cyan
& $Shorebird patch android --no-confirm
if ($LASTEXITCODE -ne 0) { throw "shorebird patch android fehlgeschlagen!" }

Write-Host "FERTIG! Stiller OTA-Patch ist live." -ForegroundColor Green
Write-Host "Auf Handy/Tablet laedt Joshbox ihn automatisch im Hintergrund und fragt nach Neustart." -ForegroundColor Green
