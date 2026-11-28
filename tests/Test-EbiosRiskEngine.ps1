$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "..\src\Invoke-EbiosRiskEngine.ps1")

$rows = Import-Csv (Join-Path $PSScriptRoot "..\data\sample_risks.csv")
$assessed = Invoke-EbiosAssessment -Rows $rows -Appetite 6

if ($assessed.Count -ne 6) { throw "Expected 6 risks, got $($assessed.Count)" }
if ($assessed[0].RiskId -ne "RSK-01") { throw "Expected highest residual risk RSK-01, got $($assessed[0].RiskId)" }
if ($assessed[0].ResidualScore -ne 12) { throw "Expected RSK-01 residual 12, got $($assessed[0].ResidualScore)" }
if (-not $assessed[0].ExceedsAppetite) { throw "Expected RSK-01 to exceed appetite" }

$low = @($assessed | Where-Object { $_.RiskId -eq "RSK-05" })[0]
if ($low.ExceedsAppetite) { throw "Expected RSK-05 (residual 3) to be within appetite" }

$tempOut = Join-Path $env:TEMP "ebios_test_out"
$paths = Export-EbiosOutputs -Risks $assessed -Appetite 6 -TargetDir $tempOut
foreach ($p in $paths.Values) {
    if (-not (Test-Path $p)) { throw "Missing EBIOS output: $p" }
}
Remove-Item -Recurse -Force $tempOut

Write-Output "PASS: All EBIOS RM Risk Register tests passed."
