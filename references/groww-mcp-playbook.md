Last verified: 2026-12-06
> **Staleness rule:** If Groww MCP schemas or tool availability change, re-inspect `<appDataDir>\mcp\groww\*.json`.

# Groww MCP Playbook & Script Integration

> **Broker Compatibility:** Groww MCP is the tested live integration; users on Zerodha Kite MCP or CSV exports can still use the analysis frameworks and tax rules with their own data.

## 1. Mandatory Tool Routing Table

| Task Need | Exact Groww MCP Tool | Key Parameters & Rules |
|---|---|---|
| **Current IST date, weekday & market open/closed** | `resolve_market_time_and_calendar` | **ALWAYS call first** before any date, "today", or market-status statement. Never infer market status from system clock alone. |
| **Demat Equity & ETF Holdings** | `get_equity_portfolio_holdings` | Pass `extra_cols: ["quantity","average_price","invested_value","title","t1_quantity","pledge_quantity","demat_free_quantity","corporate_action_additional_quantity"]`. |
| **Idle Cash / Margin** | `get_available_margin_details` | Use `clear_cash` and `equity_margin_details.cnc_balance_available`. |
| **Intraday / Open Positions** | `get_my_trading_positions_today` | Check before concluding P&L or active trades. |
| **Live / Last Traded Prices (up to 50/call)** | `get_ltp` | `segment: "CASH"`. Set `query_type: "Stocks"` for equities and `query_type: "etf"` for ETFs (separate calls). Prefer `NSE-...` keys and match `symbol` to `trading_symbol`. |
| **Batch Fundamentals (Portfolio Audit)** | `fetch_stocks_fundamental_data` | `view: "stats_only"`, ~12–15 `company_names` per call. Include `marketCap`, `peRatio`, `pbRatio`, `roe`, `industryPe`, `dividendYieldInPercent`, `debtToEquity`, `returnOnAssets`, `operatingProfitMargin`, `evToEbitda`. |
| **Deep Single-Stock Analysis** | `fetch_stocks_fundamental_data` | `view: "fundamentals"` (returns `fundamentals_stats` + Income Statement, Balance Sheet, Cash Flow). |
| **Stock / ETF / Technical Screeners** | `fetch_fundamentals_screener`, `fetch_etf_screener`, `fetch_technical_screener` | Returns `results[]` with `nse_script_code`, `market_cap`, `market_cap_category` (`LARGECAP`, etc.), and opaque `sector_code`. |
| **IPOs & Market Movers** | `fetch_ipo_listings`, `fetch_ipo_details`, `fetch_market_movers_and_trending_stocks_funds` | Use for Daily Briefings and Opportunity Radar. |
| **Budget 2026 Policy Context** | `get_budget_announcement` | Mandatory if user asks about Union Budget 2026 impacts. |
| **Mutual Fund Holdings** | `get_mutualfund_details` | **UNSUPPORTED** (returns `"GROWWMCP doesn't support mutual fund details"`). Ask user for MF screenshot, CSV, or typed list. |

---

## 2. Verified Groww MCP Quirks (Handle Automatically)

1. **Rounded Display Strings in Holdings:**  
   `get_equity_portfolio_holdings` formats `invested_value`, `current_value`, `p&l`, and summary totals as rounded strings like `"58.4 Thousands"` or `"1.53 Lakhs"`. **Never use these strings for exact arithmetic.** Save the raw output and run `scripts/portfolio_metrics.ps1` with a fresh `get_ltp` snapshot (`quantity * average_price` and `quantity * ltp`).
2. **Lookalike Slugs in `fetch_stocks_fundamental_data`:**  
   `result.content` is keyed by company slug (e.g., `larsen-toubro-ltd`) with ratios under `fundamentals_stats`. Partial name searches often return **lookalike companies** in the same response (e.g., querying `"ITC"` also returns `itc-hotels-ltd-463`; `"Biocon"` returns `natural-biocon-india-ltd`; `"KCP"` returns `kcp-sugar...`; `"NCC"` returns `ncc-blue-water...`; `"Tata Motors"` returns `tata-motors-ltd` and `tata-motors-ltd-22`). **Always match the exact company slug/title** before reading stats!
3. **Sector & Cap Availability (Verified 2026-12-06):**  
   - `fetch_stocks_fundamental_data` does **not** return a sector/industry name field, and `cappedType` is often absent/blank.
   - `fetch_fundamentals_screener` returns `market_cap_category` (e.g. `LARGECAP`), plus an opaque `sector_code` (`GSC-00064`), **not** a human-readable sector name.
   - **Rule:** Whenever grouping a portfolio by sector, explicitly label the sector column **"model-classified"**.

---

## 3. Preparing Inputs for `scripts/portfolio_metrics.ps1`

When MCP output is saved to disk (or copied to scratch JSON):
1. **Holdings JSON (`-GrowwHoldingsPath`):** Raw `get_equity_portfolio_holdings` response containing `result.holdings[]`.
2. **LTP JSON (`-LtpPath`):** One or more `get_ltp` responses containing `result.ltp_results` (map of `"NSE-..."` / `"BSE-..."` keys to `{ symbol, ltp }`). Pass separate Stocks and ETF files directly; if both NSE and BSE exist for a symbol, the script prefers NSE.
3. **Mutual Funds JSON (`-MutualFundsPath`, optional):** When the user provides an MF screenshot or list, save a UTF-8 JSON array:
   ```json
   [
     { "name": "Sample Small Cap Fund Direct Growth", "invested": 20000, "current": 22500, "category": "Small Cap" }
   ]
   ```
4. **Run command:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File "~/.gemini/config/skills/nse-portfolio-review/scripts/portfolio_metrics.ps1" -GrowwHoldingsPath "<holdings.json>" -LtpPath "<stocks_ltp.json>","<etf_ltp.json>" [-MutualFundsPath "<mf.json>"]
   ```
