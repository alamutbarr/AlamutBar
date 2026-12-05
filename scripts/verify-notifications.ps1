$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$reportDir = Join-Path ([IO.Path]::GetTempPath()) ('alamut-notifications-' + [guid]::NewGuid().ToString('N'))
$previousDatabase = $env:DB_ENGINE
$previousChromium = $env:PLAYWRIGHT_CHROMIUM_CHANNEL
$previousBytecode = $env:PYTHONDONTWRITEBYTECODE

Push-Location $projectRoot
try {
    $env:DB_ENGINE = 'sqlite'
    $env:PYTHONDONTWRITEBYTECODE = '1'
    & .\backend\.venv\Scripts\python.exe backend\manage.py test logistics.tests.test_notifications logistics.tests.test_api.FreightTests.test_create_persists_event_notification_audit
    if ($LASTEXITCODE -ne 0) { throw 'Notification API tests failed.' }

    if (!$env:PLAYWRIGHT_CHROMIUM_CHANNEL -and (Test-Path 'C:\Program Files\Google\Chrome\Application\chrome.exe')) {
        $env:PLAYWRIGHT_CHROMIUM_CHANNEL = 'chrome'
    }
    Push-Location frontend
    try {
        & npm.cmd run test:notifications -- --reporter line --output $reportDir
        if ($LASTEXITCODE -ne 0) { throw "Notification browser tests failed. Output: $reportDir" }
    } finally {
        Pop-Location
    }
} finally {
    $env:DB_ENGINE = $previousDatabase
    $env:PLAYWRIGHT_CHROMIUM_CHANNEL = $previousChromium
    $env:PYTHONDONTWRITEBYTECODE = $previousBytecode
    Pop-Location
}
