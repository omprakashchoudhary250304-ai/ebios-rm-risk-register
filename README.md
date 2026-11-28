# EBIOS RM & ISO 27005 Cybersecurity Risk Register

An automated cybersecurity risk assessment engine aligned with **ANSSI's EBIOS Risk Manager** methodology and **ISO/IEC 27005**, built for GRC analysts and cybersecurity management teams.

## Key Features
- **EBIOS RM Scoring Model:** Evaluates business values, feared events, and risk sources using Likelihood (1–4) × Gravity (1–4).
- **Control Effectiveness Reduction:** Computes both **Inherent Risk** and **Residual Risk** after existing security controls.
- **Risk Appetite Governance:** Automatically flags scenarios exceeding organizational risk appetite and prioritizes treatment plans.
- **Visual Risk Heatmap:** Generates a color-coded 4×4 EBIOS RM **HTML Heatmap**, **Markdown Executive Summary**, and **CSV Register**.

## Quick Start
Run on sample enterprise risk scenarios:
```powershell
powershell -ExecutionPolicy Bypass -File .\src\Invoke-EbiosRiskEngine.ps1 -RiskAppetiteThreshold 6
```
Run automated tests:
```powershell
powershell -ExecutionPolicy Bypass -File .\tests\Test-EbiosRiskEngine.ps1
```

## Author
**Omprakash Choudhary** — MSc Cybersecurity Management @ ECE Paris
