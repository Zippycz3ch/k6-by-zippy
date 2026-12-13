param([switch]$Smoke)

$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot 'docker')
try {
    docker info > $null
    if ($LASTEXITCODE -ne 0) { throw 'Start Docker before running setup.' }

    if (-not (Test-Path .env) -and -not $env:K6_INFLUXDB_TOKEN) {
        $bytes = New-Object byte[] 32
        $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        try {
            $rng.GetBytes($bytes)
        }
        finally {
            $rng.Dispose()
        }
        $token = [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
        Set-Content -LiteralPath .env -Value "K6_INFLUXDB_TOKEN=$token" -Encoding Ascii
    }

    docker compose up -d --build --wait --wait-timeout 60
    if ($LASTEXITCODE -ne 0) {
        throw 'Setup failed. For an existing InfluxDB volume, set its original token in docker/.env.'
    }

    if (-not $Smoke -and -not [Console]::IsInputRedirected) {
        $answer = Read-Host 'Run the showcase API and UI tests now? [Y/n]'
        $Smoke = $answer -match '^\s*(y(es)?)?\s*$'
    }

    $failed = $false
    if ($Smoke) {
        $tags = @('--tag', 'project=quickPizza', '--tag', 'release=setup', '--tag', 'buildId=00000000')
        docker compose exec -T k6 k6 run /tests/API/apiSample.js --tag testName=K6-API-apiSample --tag testType=K6-API @tags
        if ($LASTEXITCODE -ne 0) { $failed = $true }
        docker compose exec -T k6 k6 run /tests/UI/uiSample.ts --tag testName=K6-UI-quickPizzaSample --tag testType=K6-UI @tags
        if ($LASTEXITCODE -ne 0) { $failed = $true }
    }

    $line = '=' * 56
    Write-Host "`n$line"
    Write-Host '  Setup complete.' -ForegroundColor Green
    Write-Host ''
    Write-Host '  Grafana dashboards: http://localhost:3000/dashboards'
    Write-Host '  Grafana login:      admin / admin'
    Write-Host ''
    Write-Host '  InfluxDB UI:        http://localhost:8086'
    Write-Host '  InfluxDB login:     k6user / k6password'
    Write-Host "$line`n"

    if ($failed) { throw 'Showcase tests failed. Check the k6 output above.' }
}
finally {
    Pop-Location
}
