param([switch]$BuildOnly)
$ErrorActionPreference = 'Stop'
$url = $env:API_BASE_URL
if (!$url) { throw "Isi API_BASE_URL terlebih dahulu." }
$url = $url.TrimEnd("/") + "/"
if (!$BuildOnly) {
$health = Invoke-RestMethod -Uri $url -TimeoutSec 30
if (!$health.success -or $health.data.database -ne 'connected' -or $health.data.version -ne '1.2.0') {
    throw 'Pasang upgrade.sql dan patch PHP V1.2 terlebih dahulu.'
}
$dept = Invoke-RestMethod -Uri ($url + 'auth/departments') -TimeoutSec 30
if (!$dept.success -or !$dept.data) {throw 'Periksa endpoint divisi.'}
}
Push-Location -LiteralPath (Join-Path $PSScriptRoot 'flutter_app')
try {
$keytool = Join-Path $env:ProgramFiles 'Android\Android Studio\jbr\bin\keytool.exe'
if (!(Test-Path -LiteralPath $keytool)) { $keytool = (Get-Command keytool.exe).Source }
flutter pub get
if ($LASTEXITCODE) { throw 'flutter pub get gagal' }
flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings
if ($LASTEXITCODE) { throw 'Analisis Flutter gagal' }
flutter test --no-pub
if ($LASTEXITCODE) { throw 'Tes gagal' }
$keyDir = Join-Path $env:USERPROFILE '.helpdesk-demo'
New-Item -ItemType Directory -Force -Path $keyDir | Out-Null
$env:HD_DEMO_KEY = Join-Path $keyDir 'helpdesk-demo.p12'
$secret = $null
try {
    if (!(Test-Path -LiteralPath $env:HD_DEMO_KEY)) {throw 'Kunci V1.1 tidak ditemukan. Pulihkan helpdesk-demo.p12 dari cadangan.'}
    $secret = Read-Host 'Sandi kunci demo (minimal 12 karakter)' -AsSecureString
    if ($secret.Length -lt 12) { throw 'Sandi terlalu pendek.' }
    $env:HD_DEMO_PASSWORD = [System.Net.NetworkCredential]::new('', $secret).Password
    & $keytool -list -keystore $env:HD_DEMO_KEY -storepass:env HD_DEMO_PASSWORD -alias helpdesk-demo
    if ($LASTEXITCODE) { throw 'Periksa sandi dan kunci demo.' }
    flutter build apk --release --no-pub "--dart-define=API_BASE_URL=$url"
    if ($LASTEXITCODE) { throw 'Build gagal. Periksa pesan Gradle di atas.' }
    $apk = Join-Path $PSScriptRoot 'IT-Helpdesk-Online-V1.2.apk'
    Copy-Item -LiteralPath '.\build\app\outputs\flutter-apk\app-release.apk' -Destination $apk -Force
    Write-Host "Berhasil. Salin APK ke HP dari $apk"
} finally {
    Remove-Item Env:HD_DEMO_PASSWORD, Env:HD_DEMO_KEY -ErrorAction SilentlyContinue
    if ($secret) { $secret.Dispose() }
}

} finally { Pop-Location }
