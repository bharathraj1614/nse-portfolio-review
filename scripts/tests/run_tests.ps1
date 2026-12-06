$ErrorActionPreference = 'Stop'

$testsDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scriptPath = Join-Path (Split-Path -Parent $testsDir) 'portfolio_metrics.ps1'
$holdingsPath = Join-Path $testsDir 'fixture_holdings.json'
$ltpPath = Join-Path $testsDir 'fixture_ltp.json'

$jsonOut = & $scriptPath -GrowwHoldingsPath $holdingsPath -LtpPath $ltpPath -AsJson
if ($LASTEXITCODE -ne 0) {
    Write-Output "FAIL: portfolio_metrics.ps1 exited with $LASTEXITCODE"
    exit 1
}

$res = $jsonOut | ConvertFrom-Json
$failures = New-Object System.Collections.Generic.List[string]

function Assert-Near {
    param([string]$Label, [double]$Actual, [double]$Expected, [double]$Tol)
    $diff = [math]::Abs($Actual - $Expected)
    if ($diff -gt $Tol) {
        $failures.Add("$Label -> expected $Expected (+/- $Tol), got $Actual")
    } else {
        Write-Output ("PASS: {0} = {1} (expected {2})" -f $Label, $Actual, $Expected)
    }
}

Assert-Near "Direct Invested" $res.summary.direct_total.invested 2050.0 0.01
Assert-Near "Direct Current" $res.summary.direct_total.current 2000.0 0.01
Assert-Near "Direct PnL" $res.summary.direct_total.pnl -50.0 0.01
Assert-Near "Direct PnL %" $res.summary.direct_total.pnl_pct -2.439 0.01

$bySym = @{}
foreach ($h in $res.holdings) { $bySym[$h.symbol] = $h }

Assert-Near "Weight A %" $bySym['A'].direct_weight_pct 60.0 0.01
Assert-Near "Weight B %" $bySym['B'].direct_weight_pct 37.5 0.01
Assert-Near "Weight C %" $bySym['C'].direct_weight_pct 2.5 0.01
Assert-Near "LTP B prefers NSE over BSE" $bySym['B'].ltp 150.0 0.01

Assert-Near "HHI" $res.concentration_direct.hhi 0.50125 0.001
Assert-Near "Effective N" $res.concentration_direct.effective_n 1.995 0.01

Assert-Near "Exit Cost A" $bySym['A'].est_exit_cost 29.50 0.01
Assert-Near "Exit Cost A %" $bySym['A'].est_exit_cost_pct 2.46 0.01
Assert-Near "Exit Cost B" $bySym['B'].est_exit_cost 29.50 0.01
Assert-Near "Exit Cost B %" $bySym['B'].est_exit_cost_pct 3.93 0.01
Assert-Near "Exit Cost C" $bySym['C'].est_exit_cost 5.605 0.01
Assert-Near "Exit Cost C %" $bySym['C'].est_exit_cost_pct 11.21 0.01

foreach ($sym in @('A','B','C')) {
    if (-not $bySym[$sym].exit_cost_flagged) {
        $failures.Add("Expected $sym exit_cost_flagged = true")
    } else {
        Write-Output "PASS: $sym exit_cost_flagged = true"
    }
}

$y3 = $res.wealth_simulator | Where-Object { $_.years -eq 3 } | Select-Object -First 1
Assert-Near "Sim 3Y 12% Nominal" $y3.moderate_12pct.nominal 2809.86 1.0
Assert-Near "Sim 3Y 12% Real" $y3.moderate_12pct.real 2359.21 1.0

# Multi-file LTP test
$ltpPart1 = Join-Path $testsDir 'fixture_ltp_part1.json'
$ltpPart2 = Join-Path $testsDir 'fixture_ltp_part2.json'
$multiJsonOut = & $scriptPath -GrowwHoldingsPath $holdingsPath -LtpPath @($ltpPart1, $ltpPart2) -AsJson
if ($LASTEXITCODE -ne 0) {
    Write-Output "FAIL: multi-file portfolio_metrics.ps1 exited with $LASTEXITCODE"
    exit 1
}
$mRes = $multiJsonOut | ConvertFrom-Json
Assert-Near "Multi-LTP matched count" $mRes.summary.ltp_matched_count 3 0.01
Assert-Near "Multi-LTP derived count" $mRes.summary.derived_price_count 0 0.01
Assert-Near "Multi-LTP Direct Current" $mRes.summary.direct_total.current 2000.0 0.01

if ($failures.Count -gt 0) {
    Write-Output "`nFAILURES:"
    foreach ($f in $failures) { Write-Output "  FAIL: $f" }
    exit 1
}

Write-Output "`nALL TESTS PASSED"
exit 0
