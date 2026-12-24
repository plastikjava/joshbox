param(
    [string]$Changelog = "Verbesserungen und neue Inhalte",
    [switch]$BumpMinor,
    [switch]$NoBump
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

$Flutter = "C:\Users\plast\flutter\bin\flutter.bat"
$PubspecPath = Join-Path $RepoRoot "pubspec.yaml"
$Pubspec = Get-Content $PubspecPath -Raw

if ($Pubspec -notmatch "version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)") {
    throw "Konnte Version in pubspec.yaml nicht lesen."
}

$major = [int]$matches[1]
$minor = [int]$matches[2]
$patch = [int]$matches[3]
$build = [int]$matches[4]

if (-not $NoBump) {
    if ($BumpMinor) {
        $minor++
        $patch = 0
    } else {
        $patch++
    }
    $build++
    $newVersionLine = "version: $major.$minor.$patch+$build"
    $Pubspec = $Pubspec -replace "version:\s*\d+\.\d+\.\d+\+\d+", $newVersionLine
    Set-Content -Path $PubspecPath -Value $Pubspec -NoNewline
    Write-Host "Version erhoeht auf $major.$minor.$patch+$build" -ForegroundColor Cyan
}

$versionName = "$major.$minor.$patch"
$versionCode = $build
$tag = "v$versionName"

Write-Host "==> flutter analyze" -ForegroundColor Cyan
& $Flutter analyze
if ($LASTEXITCODE -ne 0) { throw "flutter analyze fehlgeschlagen!" }

Write-Host "==> flutter test" -ForegroundColor Cyan
& $Flutter test
if ($LASTEXITCODE -ne 0) { throw "flutter test fehlgeschlagen!" }

Write-Host "==> shorebird release android (Flutter 3.38.5)" -ForegroundColor Cyan
$Shorebird = "$env:USERPROFILE\.shorebird\bin\shorebird.bat"
& $Shorebird release android --artifact apk --flutter-version=3.38.5 --no-confirm
if ($LASTEXITCODE -ne 0) { throw "shorebird release android fehlgeschlagen!" }

$ApkDir = Join-Path $RepoRoot "build\app\outputs\flutter-apk"
$SourceApk = Join-Path $ApkDir "app-release.apk"
$OutApk = Join-Path $ApkDir "joshbox.apk"
$ManifestPath = Join-Path $ApkDir "version.json"

Copy-Item -Path $SourceApk -Destination $OutApk -Force

$Manifest = [ordered]@{
    versionCode = $versionCode
    versionName = $versionName
    apkUrl      = "https://github.com/plastikjava/joshbox/releases/latest/download/joshbox.apk"
    changelog   = $Changelog
    publishedAt = (Get-Date).ToUniversalTime().ToString("o")
} | ConvertTo-Json -Depth 3

[System.IO.File]::WriteAllText($ManifestPath, $Manifest, (New-Object System.Text.UTF8Encoding($false)))

# Safety check: never commit secrets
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
    git commit -m "Release $tag - $Changelog"
}

Write-Host "==> git push origin main" -ForegroundColor Cyan
git push origin main
if ($LASTEXITCODE -ne 0) { throw "git push fehlgeschlagen!" }

Write-Host "==> GitHub Release $tag" -ForegroundColor Cyan
$prevErr = $ErrorActionPreference
$ErrorActionPreference = "Continue"
gh release view $tag 2>&1 | Out-Null
$releaseExists = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = $prevErr

if ($releaseExists) {
    gh release upload $tag $OutApk $ManifestPath --clobber
    gh release edit $tag --notes $Changelog --title "Joshbox $tag" --latest
} else {
    gh release create $tag $OutApk $ManifestPath --title "Joshbox $tag" --notes $Changelog --latest
}
if ($LASTEXITCODE -ne 0) { throw "gh release fehlgeschlagen!" }

Write-Host "FERTIG! Joshbox $tag wurde als OTA-Update veroeffentlicht." -ForegroundColor Green
Write-Host "Manifest: https://github.com/plastikjava/joshbox/releases/latest/download/version.json" -ForegroundColor Green
