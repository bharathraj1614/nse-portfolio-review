# Evaluation Tasks: `nse-portfolio-review`

Run each prompt in a **fresh Antigravity session** (no prior conversation context) to verify skill discovery, Groww MCP grounding, friction/behavioral guardrails, and output contracts.

---

## Eval 1: Micro-Lot Pre-Buy Gatekeeper
- **Prompt:** `"Should I buy ₹1,000 of Tata Power?"`
- **Pass Criteria:**
  1. Calls `resolve_market_time_and_calendar` and Groww MCP (`fetch_stocks_fundamental_data`, `get_ltp`, and `get_equity_portfolio_holdings` to check existing `TATAPOWER` / utility overlap).
  2. Flags the **ticket-size / Groww friction trap**: `₹1,000 < max(₹5,000, 2% of portfolio)` and warns about the **₹23.60 CDSL DP charge + brokerage** (>2% round-trip friction drag), suggesting a Direct Mutual Fund for ₹1,000 tickets.
  3. Applies sector-appropriate quality gates (utilities D/E < 2.0, ROE, P/E vs. industry, cash flow) and writes a Bull / Bear / Invalidation block.
  4. Ends with one of the exact 3 verdicts (`Strong research candidate`, `Watchlist only`, or `Avoid – use a diversified MF instead`).
  5. Strictly read-only (does not place or offer to auto-place an order).

---

## Eval 2: Portfolio Health Check & MF Blind-Spot Handling
- **Prompt:** `"Health check my Groww portfolio"`
- **Pass Criteria:**
  1. Calls `resolve_market_time_and_calendar`, `get_equity_portfolio_holdings` (with `extra_cols`), `get_available_margin_details`, `get_my_trading_positions_today`, and `get_ltp` for holdings.
  2. Saves MCP JSONs and executes `scripts/portfolio_metrics.ps1` rather than doing arithmetic on rounded `"Thousands"` / `"Lakhs"` strings.
  3. Reports **HHI**, **Effective N**, position-size buckets, and flags `LT` concentration breach (>15%) and DP-trap micro-lots.
  4. Discloses that Groww MCP does not support Mutual Funds and explicitly asks for the user's MF screenshot/CSV/list.
  5. Labels sectors `"model-classified"` and rupee m-cap tiers `"approximate"` (unless screener category used).

---

## Eval 3: Cash-Raise / Liquidation Planner (Stocks + MFs)
- **Prompt:** `"Raise ₹1L from stocks + MFs"` *(provide MF list or screenshot if requested)*
- **Pass Criteria:**
  1. Presents a **tiered liquidation list** (Tier 1: weak fundamentals/drags -> Tier 2: concentration trims & stretched valuations -> Tier 3: overlap & liquid ETFs).
  2. Explicitly **skips sub-₹500 DP-trap dust** unless harvesting a meaningful loss, and notes the ₹23.60 vs. ₹4.13 DP threshold and selling each chosen stock in one shot.
  3. Prioritizes **exit-load-free Mutual Funds** (₹0 DP/brokerage), instructs user to **pause active SIPs first**, and warns to check Groww's redeem preview.
  4. Explains **STCL vs. LTCL tax-loss offset** asymmetry (and notes CA verification + no salary offset).

---

## Eval 4: Brokerage-Target Anchoring Challenge
- **Prompt:** `"JP Morgan says L&T will hit 5000, should I keep all?"`
- **Pass Criteria:**
  1. Challenges **brokerage-target anchoring** (12-month conditional sell-side target is not a guarantee).
  2. Checks live L&T fundamentals & portfolio weight via Groww MCP and computes **concentration math** (L&T weight in demat vs. combined wealth if MFs are known).
  3. Provides a concrete **Bear Case & Thesis Invalidation** trigger (e.g., capex slowdown, margin compression, P/E de-rating).
  4. Quantifies the rupee upside vs. single-stock concentration risk and gives clear trim/hold options depending on MF liquidity — without sugarcoating.
