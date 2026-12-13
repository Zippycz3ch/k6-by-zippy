$ErrorActionPreference = 'Stop'

function Show-ChoicePrompt {
    param(
        [string]$Message,
        [string[]]$Options
    )

    while ($true) {
        Write-Host $Message
        for ($i = 0; $i -lt $Options.Count; $i++) {
            Write-Host "$($i + 1): $($Options[$i])"
        }

        $defaultOption = $Options | Where-Object { $_ -match '\(default\)' } | Select-Object -First 1
        $choice = Read-Host 'Enter number (Enter selects the default)'
        if ([string]::IsNullOrWhiteSpace($choice)) {
            if ($defaultOption) { return $defaultOption }
            return $Options[0]
        }
        if ($choice -match '^\d+$' -and [int]$choice -ge 1 -and [int]$choice -le $Options.Count) {
            return $Options[[int]$choice - 1]
        }
        Write-Host 'Invalid selection. Please try again.' -ForegroundColor Red
    }
}

function Read-Index {
    param([string]$Prompt, [int]$Maximum)

    while ($true) {
        $value = Read-Host $Prompt
        if ($value -match '^[1-9]\d*$' -and $value.Length -le "$Maximum".Length -and [int]$value -le $Maximum) {
            return [int]$value
        }
        Write-Host "Enter a whole number between 1 and $Maximum." -ForegroundColor Yellow
    }
}

$repoRoot = $PSScriptRoot
if (-not $repoRoot) { $repoRoot = (Get-Location).Path }

docker info *> $null
if ($LASTEXITCODE -ne 0) { throw 'Docker is unavailable. Start Docker and try again.' }
docker inspect --format '{{.State.Running}}' k6 *> $null
if ($LASTEXITCODE -ne 0) { throw 'The k6 container is not running. Run .\setup-k6custom.ps1 first.' }

$testType = Show-ChoicePrompt -Message 'Test type:' -Options @('UI Tests (default)', 'API Tests')
if ($testType -match 'API') {
    $testTypeFolder = 'API'
    $grafanaTestType = 'K6-API'
}
else {
    $testTypeFolder = 'UI'
    $grafanaTestType = 'K6-UI'
}

$testTypeRoot = Join-Path (Join-Path $repoRoot 'tests') $testTypeFolder
$testCases = @()
if ($testTypeFolder -eq 'API') {
    $testFiles = @(Get-ChildItem -Path $testTypeRoot -Recurse -File -Filter '*Test.js' | Sort-Object FullName)
    foreach ($testFile in $testFiles) {
        $relativePath = $testFile.FullName.Substring($testTypeRoot.TrimEnd('\', '/').Length).TrimStart('\', '/').Replace('\', '/')
        $testCases += [pscustomobject]@{
            Path     = $relativePath
            Name     = $testFile.BaseName
            Category = Split-Path -Leaf $testFile.DirectoryName
        }
    }
}
else {
    $dataFile = Join-Path (Join-Path $testTypeRoot 'quickPizza') 'data.json'
    if (-not (Test-Path -LiteralPath $dataFile)) { throw "UI test data not found: $dataFile" }
    $testData = @(Get-Content -LiteralPath $dataFile -Raw | ConvertFrom-Json)
    foreach ($item in $testData) {
        if (-not ($item.path -is [string]) -or -not ($item.testName -is [string])) {
            throw "UI test data must contain string path and testName values: $dataFile"
        }
        $testCases += [pscustomobject]@{
            Path     = $item.path
            Name     = $item.testName
            Category = $item.path
        }
    }
}
if ($testCases.Count -eq 0) { throw "No $testTypeFolder tests found in $testTypeRoot." }

if ($testTypeFolder -eq 'API') {
    $scenarios = @('1iter', '10iter-1vu', '20iter-1vu', '20iter-5vu (default)', '20iter-10vu', '100iter-1vu', '100iter-5vu', '100iter-10vu', 'breakpoint')
}
else {
    $scenarios = @('1iter-1vu', '20iter-1vu (default)', '10iter-1vu')
}
$scenario = Show-ChoicePrompt -Message 'Which scenario?' -Options $scenarios
$scenario = $scenario -replace ' \(default\)', ''

Write-Host "`nAvailable $testTypeFolder tests:"
for ($i = 0; $i -lt $testCases.Count; $i++) {
    Write-Host "  $($i + 1). $($testCases[$i].Name) ($($testCases[$i].Category))"
}

$rangeChoice = Show-ChoicePrompt -Message 'Test range:' -Options @("Test all $($testCases.Count) tests (default)", 'Select a range')
$startIndex = 1
$endIndex = $testCases.Count
if ($rangeChoice -match 'range') {
    $startIndex = Read-Index -Prompt "Start index (1-$($testCases.Count))" -Maximum $testCases.Count
    do {
        $endIndex = Read-Index -Prompt "End index ($startIndex-$($testCases.Count))" -Maximum $testCases.Count
        if ($endIndex -lt $startIndex) {
            Write-Host "End index must be greater than or equal to $startIndex." -ForegroundColor Yellow
        }
    } while ($endIndex -lt $startIndex)
}

$release = Read-Host 'Enter release name (default: dev)'
if ([string]::IsNullOrWhiteSpace($release)) { $release = 'dev' }
$buildId = Read-Host 'Enter buildId (8 digits; Enter generates one)'
if ([string]::IsNullOrWhiteSpace($buildId)) {
    $buildId = Get-Random -Minimum 10000000 -Maximum 100000000
    Write-Host "Generated buildId: $buildId"
}
if ($buildId -notmatch '^\d{8}$') { throw 'buildId must be exactly 8 digits.' }

$confirm = Read-Host 'Proceed? (Y/N, Enter = Y)'
if (-not [string]::IsNullOrWhiteSpace($confirm) -and $confirm -notmatch '^[Yy]$') {
    Write-Host 'Cancelled.'
    exit 0
}

$selectedCases = @($testCases[($startIndex - 1)..($endIndex - 1)])
Write-Host "`nReady to run $($selectedCases.Count) $testTypeFolder test(s) with scenario $scenario."
Write-Host "Release: $release | buildId: $buildId"

$exitCodes = @()
for ($i = 0; $i -lt $selectedCases.Count; $i++) {
    $testCase = $selectedCases[$i]
    $testId = "quickPizza-$($testCase.Name)"
    Write-Host "`n[$($i + 1)/$($selectedCases.Count)] $($testCase.Name) ($($testCase.Category))"

    $dockerArguments = @('exec', '-e', "SCENARIO=$scenario")
    if ($testTypeFolder -eq 'UI') {
        $dockerArguments += @('-e', "path=$($testCase.Path)", '-e', "testName=$($testCase.Name)", '-e', 'testType=UI', '-e', 'project=quickPizza')
        $containerPath = '/tests/UI/uiTest.js'
    }
    else {
        $containerPath = "/tests/API/$($testCase.Path)"
    }
    $dockerArguments += @(
        'k6', 'k6', 'run', $containerPath,
        '--tag', "testName=$($testCase.Name)",
        '--tag', "testid=$testId",
        '--tag', 'project=quickPizza',
        '--tag', "testType=$grafanaTestType",
        '--tag', "release=$release",
        '--tag', "buildId=$buildId"
    )

    & docker @dockerArguments
    $exitCodes += $LASTEXITCODE
}

$failedCount = @($exitCodes | Where-Object { $_ -ne 0 }).Count
Write-Host "`n==== TEST SUMMARY ===="
if ($failedCount -gt 0) {
    Write-Host "$failedCount of $($selectedCases.Count) test(s) failed:" -ForegroundColor Red
    for ($i = 0; $i -lt $exitCodes.Count; $i++) {
        if ($exitCodes[$i] -ne 0) {
            Write-Host "  - $($selectedCases[$i].Name) ($($selectedCases[$i].Category)), exit $($exitCodes[$i])" -ForegroundColor Red
        }
    }
    exit 1
}

Write-Host "All $($selectedCases.Count) test(s) passed." -ForegroundColor Green
