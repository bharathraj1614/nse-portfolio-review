[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$GrowwHoldingsPath,

    [Parameter(Mandatory = $false)]
    [string[]]$LtpPath = @(),

    [Parameter(Mandatory = $false)]
    [string]$MutualFundsPath = "",

    [Parameter(Mandatory = $false)]
    [double]$MonthlySip = 0.0,

    [Parameter(Mandatory = $false)]
    [double]$InflationPct = 6.0,

    [Parameter(Mandatory = $false)]
    [double]$BrokerageCapPct = 2.5,

    [Parameter(Mandatory = $false)]
    [switch]$AsJson
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-OptProp {
    param($Obj, [string]$Name, $Default = $null)
    if ($null -eq $Obj) { return $Default }
    $p = $Obj.PSObject.Properties[$Name]
    if ($null -ne $p) { return $p.Value }
    return $Default
}

function Format-Signed {
    param([double]$Val, [string]$Prefix = "")
    $absStr = "{0:N2}" -f [math]::Abs($Val)
    if ($Val -gt 0.0001) { return "+" + $Prefix + $absStr }
    elseif ($Val -lt -0.0001) { return "-" + $Prefix + $absStr }
    else { return $Prefix + $absStr }
}

if (-not (Test-Path -LiteralPath $GrowwHoldingsPath)) {
    Write-Error "GrowwHoldingsPath not found: $GrowwHoldingsPath"
    exit 1
}

try {
    $rawHoldings = Get-Content -LiteralPath $GrowwHoldingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
} catch {
    Write-Error "Failed to parse GrowwHoldingsPath JSON: $($_.Exception.Message)"
    exit 1
}

$holdingsArr = $null
$resObj = Get-OptProp $rawHoldings 'result'
if ($null -ne $resObj -and $null -ne (Get-OptProp $resObj 'holdings')) {
    $holdingsArr = @(Get-OptProp $resObj 'holdings')
} elseif ($null -ne (Get-OptProp $rawHoldings 'holdings')) {
    $holdingsArr = @(Get-OptProp $rawHoldings 'holdings')
} else {
    Write-Error "Invalid holdings JSON schema: expected result.holdings[]"
    exit 1
}

if ($holdingsArr.Count -eq 0) {
    Write-Error "Holdings array is empty."
    exit 1
}

# Build LTP lookup map preferring NSE over BSE (supports multiple LTP files)
$ltpMap = @{}
foreach ($singleLtpPath in @($LtpPath)) {
    if ([string]::IsNullOrWhiteSpace($singleLtpPath)) { continue }
    if (-not (Test-Path -LiteralPath $singleLtpPath)) {
        Write-Error "LtpPath not found: $singleLtpPath"
        exit 1
    }
    try {
        $rawLtp = Get-Content -LiteralPath $singleLtpPath -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        Write-Error "Failed to parse LtpPath JSON ($singleLtpPath): $($_.Exception.Message)"
        exit 1
    }
    $ltpRes = $null
    $ltpTopRes = Get-OptProp $rawLtp 'result'
    if ($null -ne $ltpTopRes -and $null -ne (Get-OptProp $ltpTopRes 'ltp_results')) {
        $ltpRes = Get-OptProp $ltpTopRes 'ltp_results'
    } elseif ($null -ne (Get-OptProp $rawLtp 'ltp_results')) {
        $ltpRes = Get-OptProp $rawLtp 'ltp_results'
    } else {
        Write-Error "Invalid LTP JSON schema in ${singleLtpPath}: expected result.ltp_results"
        exit 1
    }

    foreach ($prop in $ltpRes.PSObject.Properties) {
        $key = [string]$prop.Name
        $item = $prop.Value
        $iSym = Get-OptProp $item 'symbol'
        $iLtp = Get-OptProp $item 'ltp'
        if ($null -eq $item -or $null -eq $iSym -or $null -eq $iLtp) { continue }
        $symKey = ([string]$iSym).Trim().ToUpper()
        $isNse = $key.StartsWith("NSE-")
        if (-not $ltpMap.ContainsKey($symKey)) {
            $ltpMap[$symKey] = [PSCustomObject]@{ ltp = [double]$iLtp; key = $key; is_nse = $isNse }
        } elseif ($isNse -and (-not $ltpMap[$symKey].is_nse)) {
            $ltpMap[$symKey] = [PSCustomObject]@{ ltp = [double]$iLtp; key = $key; is_nse = $isNse }
        }
    }
}

$etfSymbols = @('GOLDBEES', 'HDFCSILVER', 'TATAGOLD')
$rows = New-Object System.Collections.Generic.List[object]

foreach ($h in $holdingsArr) {
    $hSym = Get-OptProp $h 'trading_symbol'
    $hQty = Get-OptProp $h 'quantity'
    $hAvg = Get-OptProp $h 'average_price'
    if ($null -eq $hSym -or $null -eq $hQty -or $null -eq $hAvg) {
        Write-Error "Holding entry missing required fields (trading_symbol, quantity, average_price)."
        exit 1
    }
    $sym = ([string]$hSym).Trim().ToUpper()
    $title = [string](Get-OptProp $h 'title' '')
    $qty = [double]$hQty
    $avg = [double]$hAvg
    $inv = [math]::Round($qty * $avg, 4)

    $priceSource = "derived"
    $ltpVal = 0.0
    $cur = 0.0

    if ($ltpMap.ContainsKey($sym)) {
        $priceSource = "ltp"
        $ltpVal = $ltpMap[$sym].ltp
        $cur = [math]::Round($qty * $ltpVal, 4)
    } else {
        $pctRaw = [string](Get-OptProp $h 'p&l_percent' '0')
        $pctRaw = $pctRaw -replace '%', ''
        $pctNum = 0.0
        [void][double]::TryParse($pctRaw, [ref]$pctNum)
        $cur = [math]::Round($inv * (1.0 + ($pctNum / 100.0)), 4)
        if ($qty -gt 0) { $ltpVal = [math]::Round($cur / $qty, 4) }
    }

    $pnl = [math]::Round($cur - $inv, 4)
    $pnlPct = 0.0
    if ($inv -gt 0) { $pnlPct = ($pnl / $inv) * 100.0 }

    $assetType = "Equity"
    if (($etfSymbols -contains $sym) -or ($title -match '(?i)\bETF\b')) {
        $assetType = "ETF"
    }

    # Exit cost model
    $brokerageInclGst = 0.0
    $dpCharge = 0.0
    $exitCost = 0.0
    $exitCostPct = 0.0
    $exitCostFlagged = $false
    if ($cur -gt 0) {
        $rawBrok = [math]::Min(20.0, [math]::Max(5.0, 0.001 * $cur))
        $cappedBrok = [math]::Min($rawBrok, ($BrokerageCapPct / 100.0) * $cur)
        $brokerageInclGst = [math]::Round($cappedBrok * 1.18, 4)
        if ($cur -ge 100.0) { $dpCharge = 23.60 } else { $dpCharge = 4.13 }
        $exitCost = [math]::Round($brokerageInclGst + $dpCharge, 4)
        $exitCostPct = [math]::Round(($exitCost / $cur) * 100.0, 4)
        if (($exitCost / $cur) -gt 0.02) { $exitCostFlagged = $true }
    }

    $corpActionQty = 0.0
    $rawCorp = Get-OptProp $h 'corporate_action_additional_quantity'
    if ($null -ne $rawCorp) {
        $corpActionQty = [double]$rawCorp
    }

    $rows.Add([PSCustomObject]@{
        symbol = $sym
        title = $title
        asset_type = $assetType
        quantity = $qty
        average_price = [math]::Round($avg, 4)
        ltp = [math]::Round($ltpVal, 4)
        price_source = $priceSource
        invested = [math]::Round($inv, 2)
        current = [math]::Round($cur, 2)
        pnl = [math]::Round($pnl, 2)
        pnl_pct = [math]::Round($pnlPct, 4)
        direct_weight_pct = 0.0
        combined_weight_pct = 0.0
        brokerage_incl_gst = [math]::Round($brokerageInclGst, 3)
        dp_charge = $dpCharge
        est_exit_cost = [math]::Round($exitCost, 3)
        est_exit_cost_pct = [math]::Round($exitCostPct, 2)
        exit_cost_flagged = $exitCostFlagged
        corporate_action_additional_quantity = $corpActionQty
    })
}

# Optional Mutual Funds
$mfRows = New-Object System.Collections.Generic.List[object]
if ($MutualFundsPath -ne "") {
    if (-not (Test-Path -LiteralPath $MutualFundsPath)) {
        Write-Error "MutualFundsPath not found: $MutualFundsPath"
        exit 1
    }
    try {
        $rawMf = Get-Content -LiteralPath $MutualFundsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        Write-Error "Failed to parse MutualFundsPath JSON: $($_.Exception.Message)"
        exit 1
    }
    foreach ($m in @($rawMf)) {
        $mName = Get-OptProp $m 'name'
        $mInvRaw = Get-OptProp $m 'invested'
        $mCurRaw = Get-OptProp $m 'current'
        if ($null -eq $mName -or $null -eq $mInvRaw -or $null -eq $mCurRaw) {
            Write-Error "Mutual fund item missing name/invested/current."
            exit 1
        }
        $mInv = [double]$mInvRaw
        $mCur = [double]$mCurRaw
        $mPnl = $mCur - $mInv
        $mPct = 0.0
        if ($mInv -gt 0) { $mPct = ($mPnl / $mInv) * 100.0 }
        $mCat = [string](Get-OptProp $m 'category' 'Uncategorized')
        if ($mCat -eq "") { $mCat = "Uncategorized" }
        $mfRows.Add([PSCustomObject]@{
            name = [string]$mName
            category = $mCat
            invested = [math]::Round($mInv, 2)
            current = [math]::Round($mCur, 2)
            pnl = [math]::Round($mPnl, 2)
            pnl_pct = [math]::Round($mPct, 2)
        })
    }
}

# Totals
$eqRows = @($rows | Where-Object { $_.asset_type -eq 'Equity' })
$etfRows = @($rows | Where-Object { $_.asset_type -eq 'ETF' })

$eqInv = 0.0; $eqCur = 0.0
foreach ($r in $eqRows) { $eqInv += $r.invested; $eqCur += $r.current }
$etfInv = 0.0; $etfCur = 0.0
foreach ($r in $etfRows) { $etfInv += $r.invested; $etfCur += $r.current }

$directInv = [math]::Round($eqInv + $etfInv, 2)
$directCur = [math]::Round($eqCur + $etfCur, 2)
$directPnl = [math]::Round($directCur - $directInv, 2)
$directPct = 0.0
if ($directInv -gt 0) { $directPct = [math]::Round(($directPnl / $directInv) * 100.0, 4) }

$mfInvTot = 0.0; $mfCurTot = 0.0
foreach ($m in $mfRows) { $mfInvTot += $m.invested; $mfCurTot += $m.current }
$mfInvTot = [math]::Round($mfInvTot, 2)
$mfCurTot = [math]::Round($mfCurTot, 2)
$mfPnlTot = [math]::Round($mfCurTot - $mfInvTot, 2)
$mfPctTot = 0.0
if ($mfInvTot -gt 0) { $mfPctTot = [math]::Round(($mfPnlTot / $mfInvTot) * 100.0, 2) }

$combInv = [math]::Round($directInv + $mfInvTot, 2)
$combCur = [math]::Round($directCur + $mfCurTot, 2)
$combPnl = [math]::Round($combCur - $combInv, 2)
$combPct = 0.0
if ($combInv -gt 0) { $combPct = [math]::Round(($combPnl / $combInv) * 100.0, 4) }

# Weights & Concentration (Direct)
foreach ($r in $rows) {
    if ($directCur -gt 0) { $r.direct_weight_pct = [math]::Round(($r.current / $directCur) * 100.0, 4) }
    if ($combCur -gt 0) { $r.combined_weight_pct = [math]::Round(($r.current / $combCur) * 100.0, 4) }
}

$sortedDirect = @($rows | Sort-Object current -Descending)

function Get-ConcentrationMetrics {
    param([double[]]$Values, [double]$Total)
    if ($Total -le 0 -or $Values.Count -eq 0) {
        return [PSCustomObject]@{ top1_pct = 0; top3_pct = 0; top5_pct = 0; top10_pct = 0; hhi = 0; effective_n = 0 }
    }
    $sortedVals = @($Values | Sort-Object -Descending)
    $hhi = 0.0
    foreach ($v in $sortedVals) {
        $w = $v / $Total
        $hhi += ($w * $w)
    }
    $effN = 0.0
    if ($hhi -gt 0) { $effN = 1.0 / $hhi }

    $t1 = 0.0; $t3 = 0.0; $t5 = 0.0; $t10 = 0.0
    for ($i = 0; $i -lt $sortedVals.Count; $i++) {
        if ($i -lt 1) { $t1 += $sortedVals[$i] }
        if ($i -lt 3) { $t3 += $sortedVals[$i] }
        if ($i -lt 5) { $t5 += $sortedVals[$i] }
        if ($i -lt 10) { $t10 += $sortedVals[$i] }
    }
    return [PSCustomObject]@{
        top1_pct = [math]::Round(($t1 / $Total) * 100.0, 2)
        top3_pct = [math]::Round(($t3 / $Total) * 100.0, 2)
        top5_pct = [math]::Round(($t5 / $Total) * 100.0, 2)
        top10_pct = [math]::Round(($t10 / $Total) * 100.0, 2)
        hhi = [math]::Round($hhi, 5)
        effective_n = [math]::Round($effN, 3)
    }
}

$directVals = @($sortedDirect | ForEach-Object { [double]$_.current })
$directConc = Get-ConcentrationMetrics -Values $directVals -Total $directCur

$combinedConc = $null
if ($mfRows.Count -gt 0) {
    $allVals = @($directVals + @($mfRows | ForEach-Object { [double]$_.current }))
    $combinedConc = Get-ConcentrationMetrics -Values $allVals -Total $combCur
}

# Buckets
$buckets = New-Object System.Collections.Generic.List[object]
foreach ($thresh in @(500, 1000, 2000, 5000)) {
    $b = @($sortedDirect | Where-Object { $_.current -lt $thresh })
    $bCur = 0.0; $bPnl = 0.0
    foreach ($x in $b) { $bCur += $x.current; $bPnl += $x.pnl }
    $bWt = 0.0
    if ($directCur -gt 0) { $bWt = [math]::Round(($bCur / $directCur) * 100.0, 2) }
    $buckets.Add([PSCustomObject]@{
        label = "< Rs $thresh"
        count = $b.Count
        current = [math]::Round($bCur, 2)
        direct_weight_pct = $bWt
        pnl = [math]::Round($bPnl, 2)
    })
}
$bTop = @($sortedDirect | Where-Object { $_.current -ge 5000 })
$bTopCur = 0.0; $bTopPnl = 0.0
foreach ($x in $bTop) { $bTopCur += $x.current; $bTopPnl += $x.pnl }
$bTopWt = 0.0
if ($directCur -gt 0) { $bTopWt = [math]::Round(($bTopCur / $directCur) * 100.0, 2) }
$buckets.Add([PSCustomObject]@{
    label = ">= Rs 5000"
    count = $bTop.Count
    current = [math]::Round($bTopCur, 2)
    direct_weight_pct = $bTopWt
    pnl = [math]::Round($bTopPnl, 2)
})

# Concentration flags (>10% soft, >15% hard on combined total)
$concFlags = New-Object System.Collections.Generic.List[object]
foreach ($r in $sortedDirect) {
    if ($r.combined_weight_pct -gt 15.0) {
        $concFlags.Add([PSCustomObject]@{ name = $r.symbol; kind = $r.asset_type; combined_weight_pct = $r.combined_weight_pct; level = "HARD_CAP_BREACH (>15%)" })
    } elseif ($r.combined_weight_pct -gt 10.0) {
        $concFlags.Add([PSCustomObject]@{ name = $r.symbol; kind = $r.asset_type; combined_weight_pct = $r.combined_weight_pct; level = "SOFT_CAP_WATCH (>10%)" })
    }
}
foreach ($m in $mfRows) {
    $mWt = 0.0
    if ($combCur -gt 0) { $mWt = [math]::Round(($m.current / $combCur) * 100.0, 2) }
    if ($mWt -gt 15.0) {
        $concFlags.Add([PSCustomObject]@{ name = $m.name; kind = "MutualFund"; combined_weight_pct = $mWt; level = "FUND_CONCENTRATION (>15%)" })
    } elseif ($mWt -gt 10.0) {
        $concFlags.Add([PSCustomObject]@{ name = $m.name; kind = "MutualFund"; combined_weight_pct = $mWt; level = "FUND_WATCH (>10%)" })
    }
}

# Wealth Simulator
$simList = New-Object System.Collections.Generic.List[object]
$infRate = $InflationPct / 100.0
foreach ($yr in @(3, 5, 10, 15)) {
    $n = $yr * 12
    $totalContrib = [math]::Round($combCur + ($MonthlySip * $n), 2)
    $scen = @{}
    foreach ($pair in @(@('conservative_9pct', 0.09), @('moderate_12pct', 0.12), @('aggressive_15pct', 0.15))) {
        $keyName = $pair[0]
        $r = $pair[1]
        $rm = $r / 12.0
        $fvLump = $combCur * [math]::Pow(1.0 + $r, $yr)
        $fvSip = 0.0
        if ($MonthlySip -gt 0) {
            $fvSip = $MonthlySip * (([math]::Pow(1.0 + $rm, $n) - 1.0) / $rm) * (1.0 + $rm)
        }
        $nom = [math]::Round($fvLump + $fvSip, 2)
        $real = [math]::Round($nom / [math]::Pow(1.0 + $infRate, $yr), 2)
        $scen[$keyName] = [PSCustomObject]@{ nominal = $nom; real = $real }
    }
    $simList.Add([PSCustomObject]@{
        years = $yr
        total_contributed = $totalContrib
        conservative_9pct = $scen['conservative_9pct']
        moderate_12pct = $scen['moderate_12pct']
        aggressive_15pct = $scen['aggressive_15pct']
    })
}

$derivedCount = @($rows | Where-Object { $_.price_source -eq 'derived' }).Count
$flaggedExitRows = @($sortedDirect | Where-Object { $_.exit_cost_flagged })

$resultObj = [PSCustomObject]@{
    summary = [PSCustomObject]@{
        holdings_count = $rows.Count
        ltp_matched_count = ($rows.Count - $derivedCount)
        derived_price_count = $derivedCount
        equity = [PSCustomObject]@{ count = $eqRows.Count; invested = [math]::Round($eqInv, 2); current = [math]::Round($eqCur, 2); pnl = [math]::Round($eqCur - $eqInv, 2) }
        etf = [PSCustomObject]@{ count = $etfRows.Count; invested = [math]::Round($etfInv, 2); current = [math]::Round($etfCur, 2); pnl = [math]::Round($etfCur - $etfInv, 2) }
        direct_total = [PSCustomObject]@{ invested = $directInv; current = $directCur; pnl = $directPnl; pnl_pct = $directPct }
        mutual_funds = [PSCustomObject]@{ count = $mfRows.Count; invested = $mfInvTot; current = $mfCurTot; pnl = $mfPnlTot; pnl_pct = $mfPctTot }
        combined_total = [PSCustomObject]@{ invested = $combInv; current = $combCur; pnl = $combPnl; pnl_pct = $combPct }
    }
    concentration_direct = $directConc
    concentration_combined = $combinedConc
    concentration_flags = $concFlags.ToArray()
    size_buckets = $buckets.ToArray()
    exit_cost_flags_count = $flaggedExitRows.Count
    holdings = $sortedDirect
    mutual_fund_items = $mfRows.ToArray()
    simulator_params = [PSCustomObject]@{ base_corpus = $combCur; monthly_sip = $MonthlySip; inflation_pct = $InflationPct; brokerage_cap_pct = $BrokerageCapPct }
    wealth_simulator = $simList.ToArray()
}

if ($AsJson) {
    $resultObj | ConvertTo-Json -Depth 8
    exit 0
}

Write-Output "=== PORTFOLIO SUMMARY ==="
Write-Output ("Direct Holdings ({0}, LTP matched: {1}, Derived: {2}): Inv Rs {3:N2} | Cur Rs {4:N2} | PnL {5} ({6}%)" -f $rows.Count, ($rows.Count - $derivedCount), $derivedCount, $directInv, $directCur, (Format-Signed $directPnl "Rs "), (Format-Signed $directPct))
Write-Output ("  Equities ({0}): Inv Rs {1:N2} | Cur Rs {2:N2} | PnL {3}" -f $eqRows.Count, $eqInv, $eqCur, (Format-Signed ($eqCur - $eqInv) "Rs "))
Write-Output ("  ETFs     ({0}): Inv Rs {1:N2} | Cur Rs {2:N2} | PnL {3}" -f $etfRows.Count, $etfInv, $etfCur, (Format-Signed ($etfCur - $etfInv) "Rs "))
if ($mfRows.Count -gt 0) {
    Write-Output ("Mutual Funds ({0}): Inv Rs {1:N2} | Cur Rs {2:N2} | PnL {3} ({4}%)" -f $mfRows.Count, $mfInvTot, $mfCurTot, (Format-Signed $mfPnlTot "Rs "), (Format-Signed $mfPctTot))
    Write-Output ("COMBINED TOTAL: Inv Rs {0:N2} | Cur Rs {1:N2} | PnL {2} ({3}%)" -f $combInv, $combCur, (Format-Signed $combPnl "Rs "), (Format-Signed $combPct))
}

Write-Output "`n=== CONCENTRATION ==="
Write-Output ("Direct-only -> Top1: {0}% | Top3: {1}% | Top5: {2}% | Top10: {3}% | HHI: {4} | Effective N: {5}" -f $directConc.top1_pct, $directConc.top3_pct, $directConc.top5_pct, $directConc.top10_pct, $directConc.hhi, $directConc.effective_n)
if ($null -ne $combinedConc) {
    Write-Output ("Combined    -> Top1: {0}% | Top3: {1}% | Top5: {2}% | Top10: {3}% | HHI: {4} | Effective N: {5}" -f $combinedConc.top1_pct, $combinedConc.top3_pct, $combinedConc.top5_pct, $combinedConc.top10_pct, $combinedConc.hhi, $combinedConc.effective_n)
}
if ($concFlags.Count -gt 0) {
    Write-Output "Concentration Flags:"
    foreach ($cf in $concFlags) {
        Write-Output ("  [!] {0} ({1}): {2}% of combined -> {3}" -f $cf.name, $cf.kind, $cf.combined_weight_pct, $cf.level)
    }
}

Write-Output "`n=== POSITION SIZE BUCKETS (DIRECT) ==="
foreach ($b in $buckets) {
    Write-Output ("{0,-11}: {1,2} holdings | Sum Rs {2,10:N2} ({3,5:N2}%) | PnL {4}" -f $b.label, $b.count, $b.current, $b.direct_weight_pct, (Format-Signed $b.pnl "Rs "))
}

Write-Output "`n=== HOLDINGS & EXIT COST FLAGS (SORTED BY VALUE) ==="
foreach ($r in $sortedDirect) {
    $flagTag = ""
    if ($r.exit_cost_flagged) { $flagTag = " [EXIT>2%]" }
    $srcTag = ""
    if ($r.price_source -eq 'derived') { $srcTag = " [DERIVED]" }
    Write-Output ("{0,-11} | {1,-6} | Q:{2,4} | Avg:{3,8:N2} | LTP:{4,8:N2} | Cur:{5,9:N2} ({6,5:N2}%) | PnL:{7,11} ({8,7}%) | Exit:{9,6:N2} ({10,5:N2}%){11}{12}" -f $r.symbol, $r.asset_type, $r.quantity, $r.average_price, $r.ltp, $r.current, $r.direct_weight_pct, (Format-Signed $r.pnl "Rs"), (Format-Signed $r.pnl_pct), $r.est_exit_cost, $r.est_exit_cost_pct, $flagTag, $srcTag)
}

Write-Output ("`n=== WEALTH SIMULATOR (Base: Rs {0:N2} | SIP: Rs {1:N0}/mo | Inflation: {2}%) ===" -f $combCur, $MonthlySip, $InflationPct)
foreach ($s in $simList) {
    Write-Output ("{0,2}Y (In Rs {1,10:N0}) -> Cons 9%: Rs {2,10:N0} (Real Rs {3,9:N0}) | Mod 12%: Rs {4,10:N0} (Real Rs {5,9:N0}) | Agg 15%: Rs {6,10:N0} (Real Rs {7,9:N0})" -f $s.years, $s.total_contributed, $s.conservative_9pct.nominal, $s.conservative_9pct.real, $s.moderate_12pct.nominal, $s.moderate_12pct.real, $s.aggressive_15pct.nominal, $s.aggressive_15pct.real)
}
exit 0
