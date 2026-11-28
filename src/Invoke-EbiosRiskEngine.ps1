<#
.SYNOPSIS
    EBIOS Risk Manager (ANSSI) & ISO 27005 Cybersecurity Risk Register Engine.
.DESCRIPTION
    Computes inherent risk (Likelihood x Gravity, 1-16 scale), residual risk after
    control effectiveness, risk level classification against organizational appetite,
    and exports a 5x5/4x4 EBIOS RM HTML heatmap plus Markdown & CSV registers.
#>
[CmdletBinding()]
param(
    [string]$InputCsv = (Join-Path $PSScriptRoot "..\data\sample_risks.csv"),
    [int]$RiskAppetiteThreshold = 6,
    [string]$OutputDir = (Join-Path $PSScriptRoot "..\output")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-RiskBand {
    param([Parameter(Mandatory)] [double]$Score)
    if ($Score -ge 12) { return "Critical" }
    if ($Score -ge 8)  { return "High" }
    if ($Score -ge 4)  { return "Medium" }
    return "Low"
}

function Invoke-EbiosAssessment {
    param(
        [Parameter(Mandatory)] [array]$Rows,
        [int]$Appetite = 6
    )

    $assessed = foreach ($row in $Rows) {
        $likelihood = [Math]::Max(1, [Math]::Min(4, [int]$row.Likelihood))
        $gravity = [Math]::Max(1, [Math]::Min(4, [int]$row.Gravity))
        $effectiveness = [Math]::Max(0.0, [Math]::Min(0.9, [double]$row.ControlEffectiveness))

        $inherent = $likelihood * $gravity
        $residual = [Math]::Round($inherent * (1.0 - $effectiveness), 2)
        $residualLikelihood = [Math]::Max(1, [Math]::Round($likelihood * (1.0 - $effectiveness)))
        $exceedsAppetite = $residual -gt $Appetite

        [PSCustomObject]@{
            RiskId               = $row.RiskId
            BusinessValue        = $row.BusinessValue
            FearedEvent          = $row.FearedEvent
            RiskSource           = $row.RiskSource
            Likelihood           = $likelihood
            Gravity              = $gravity
            InherentScore        = $inherent
            InherentBand         = (Get-RiskBand -Score $inherent)
            ControlEffectiveness = $effectiveness
            ResidualScore        = $residual
            ResidualLikelihood   = [int]$residualLikelihood
            ResidualBand         = (Get-RiskBand -Score $residual)
            ExceedsAppetite      = $exceedsAppetite
            TreatmentPlan        = $row.TreatmentPlan
            Owner                = $row.Owner
        }
    }

    return @($assessed | Sort-Object -Property ResidualScore -Descending)
}

function Export-EbiosOutputs {
    param(
        [Parameter(Mandatory)] [array]$Risks,
        [Parameter(Mandatory)] [int]$Appetite,
        [Parameter(Mandatory)] [string]$TargetDir
    )

    New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    $csvOut = Join-Path $TargetDir "evaluated_risk_register.csv"
    $mdOut = Join-Path $TargetDir "ebios_risk_report.md"
    $htmlOut = Join-Path $TargetDir "ebios_heatmap.html"

    $Risks | Export-Csv -Path $csvOut -NoTypeInformation -Encoding UTF8

    $exceeding = @($Risks | Where-Object { $_.ExceedsAppetite }).Count
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("# EBIOS RM / ISO 27005 Cybersecurity Risk Register")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("- **Total Risk Scenarios:** $($Risks.Count)")
    [void]$sb.AppendLine("- **Risk Appetite Threshold:** $Appetite / 16")
    [void]$sb.AppendLine("- **Scenarios Exceeding Appetite:** $exceeding")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("| ID | Business Value | Feared Event | Inherent | Residual | Status | Owner | Treatment Plan |")
    [void]$sb.AppendLine("|---|---|---|---:|---:|---|---|---|")
    foreach ($r in $Risks) {
        $flag = if ($r.ExceedsAppetite) { "EXCEEDS ($($r.ResidualBand))" } else { "Within ($($r.ResidualBand))" }
        [void]$sb.AppendLine("| $($r.RiskId) | $($r.BusinessValue) | $($r.FearedEvent) | $($r.InherentScore) | $($r.ResidualScore) | $flag | $($r.Owner) | $($r.TreatmentPlan) |")
    }
    $sb.ToString() | Set-Content -Path $mdOut -Encoding UTF8

    # Build 4x4 EBIOS RM matrix (Likelihood 4..1 vs Gravity 1..4)
    $matrixRows = for ($l = 4; $l -ge 1; $l--) {
        $cells = for ($g = 1; $g -le 4; $g++) {
            $cellScore = $l * $g
            $bg = switch (Get-RiskBand -Score $cellScore) {
                "Critical" { "#fecaca" }
                "High"     { "#fed7aa" }
                "Medium"   { "#fef08a" }
                default    { "#bbf7d0" }
            }
            $ids = ($Risks | Where-Object { $_.ResidualLikelihood -eq $l -and $_.Gravity -eq $g } | ForEach-Object { $_.RiskId }) -join ", "
            "<td style='background:$bg;text-align:center;font-weight:600;height:64px;'>$ids</td>"
        }
        "<tr><th>L=$l</th>$($cells -join '')</tr>"
    }

    $tableRows = ($Risks | ForEach-Object {
        $color = if ($_.ExceedsAppetite) { "#dc2626" } else { "#16a34a" }
        "<tr><td><b>$($_.RiskId)</b></td><td>$($_.BusinessValue)</td><td>$($_.RiskSource)</td><td>$($_.InherentScore)</td><td><b>$($_.ResidualScore)</b></td><td style='color:$color;font-weight:700;'>$($_.ResidualBand)</td><td>$($_.TreatmentPlan)</td></tr>"
    }) -join "`n"

    $html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>EBIOS RM Risk Heatmap &amp; Register</title>
<style>
  body { font-family: Segoe UI, Arial, sans-serif; margin: 32px; background: #f8fafc; color: #0f172a; }
  table { border-collapse: collapse; width: 100%; background: #fff; margin-bottom: 28px; }
  th, td { border: 1px solid #cbd5e1; padding: 10px; font-size: 14px; }
  th { background: #0f172a; color: #fff; }
  .matrix { max-width: 560px; }
</style>
</head>
<body>
  <h1>EBIOS Risk Manager — Residual Risk Matrix</h1>
  <p><b>Risk Appetite Threshold:</b> $Appetite / 16 | <b>Scenarios Exceeding Appetite:</b> $exceeding of $($Risks.Count)</p>
  <table class="matrix">
    <thead><tr><th>Likelihood \ Gravity</th><th>G=1 (Minor)</th><th>G=2 (Significant)</th><th>G=3 (Severe)</th><th>G=4 (Critical)</th></tr></thead>
    <tbody>$($matrixRows -join "`n")</tbody>
  </table>
  <h2>Prioritized Risk Treatment Register</h2>
  <table>
    <thead><tr><th>ID</th><th>Business Value</th><th>Risk Source</th><th>Inherent</th><th>Residual</th><th>Residual Band</th><th>Treatment Plan</th></tr></thead>
    <tbody>$tableRows</tbody>
  </table>
</body>
</html>
"@
    $html | Set-Content -Path $htmlOut -Encoding UTF8

    return @{ Csv = $csvOut; Markdown = $mdOut; Html = $htmlOut }
}

if ($MyInvocation.InvocationName -ne ".") {
    $rows = Import-Csv -Path $InputCsv
    $assessed = Invoke-EbiosAssessment -Rows $rows -Appetite $RiskAppetiteThreshold
    $paths = Export-EbiosOutputs -Risks $assessed -Appetite $RiskAppetiteThreshold -TargetDir $OutputDir
    Write-Output "EBIOS RM assessment complete: $($assessed.Count) risks evaluated, $(@($assessed | Where-Object ExceedsAppetite).Count) exceed appetite ($RiskAppetiteThreshold)."
    Write-Output "Outputs: $($paths.Html), $($paths.Markdown), $($paths.Csv)"
}
