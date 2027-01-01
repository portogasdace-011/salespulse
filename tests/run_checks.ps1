# Model and report rules, used by both the pre-commit hook and pr.yml.
# Each tool runs only if its environment variable points at it:
#   TABULAR_EDITOR   path to TabularEditor.exe
#   FAB_INSPECTOR    path to the Fab Inspector (PBI Inspector) command-line .exe
#   INSPECTOR_RULES  path to its rules file
# With -Require (used in CI) a missing tool is a failure instead of a skip.
param([switch]$Require)

$root = Split-Path $PSScriptRoot -Parent
$failed = $false

if ($env:TABULAR_EDITOR -and (Test-Path $env:TABULAR_EDITOR)) {
    Write-Host "Checking the model with Best Practice Analyzer..."
    $model = Join-Path $root "workspace\SalesPulse.SemanticModel\definition\database.tmdl"
    $rules = Join-Path $root "tests\bpa-rules.json"
    $log = New-TemporaryFile
    # Tabular Editor 2 is a windowed program, so wait for it explicitly.
    $run = Start-Process $env:TABULAR_EDITOR -ArgumentList "`"$model`" -A `"$rules`" -G" `
        -NoNewWindow -Wait -PassThru -RedirectStandardOutput $log.FullName
    $output = Get-Content $log.FullName
    $output
    Remove-Item $log.FullName
    if ($run.ExitCode -ne 0 -or ($output -match '^::error')) { $failed = $true }
} elseif ($Require) {
    Write-Host "::error::TABULAR_EDITOR is not set"; $failed = $true
} else {
    Write-Host "Skipped model rules: TABULAR_EDITOR is not set (the pull request check runs them)."
}

if ($env:FAB_INSPECTOR -and (Test-Path $env:FAB_INSPECTOR) -and $env:INSPECTOR_RULES) {
    foreach ($report in Get-ChildItem (Join-Path $root "workspace") -Directory -Filter *.Report) {
        Write-Host "Checking $($report.Name) with Fab Inspector..."
        $output = & $env:FAB_INSPECTOR -fabricitem $report.FullName -rules $env:INSPECTOR_RULES -formats GitHub
        $code = $LASTEXITCODE
        $output
        if ($code -ne 0 -or ($output -match '^::error')) { $failed = $true }
    }
} elseif ($Require) {
    Write-Host "::error::FAB_INSPECTOR or INSPECTOR_RULES is not set"; $failed = $true
} else {
    Write-Host "Skipped report rules: FAB_INSPECTOR is not set (the pull request check runs them)."
}

if ($failed) { exit 1 }
exit 0
