# nse-portfolio-review

A read-only AI agent skill (`SKILL.md`) for Indian retail equity and mutual fund investors (NSE/BSE). It pairs structured financial-analysis checklists, Indian brokerage/DP fee math, and FY 2026–27 capital gains rules with a zero-dependency PowerShell calculation script and live **Groww MCP** integration.

> **Disclaimer:** Personal research framework only — **not** SEBI-registered investment or tax advice. Strictly read-only: the skill never places, modifies, or cancels orders.

---

## What It Does (5 Modes)

1. **Portfolio Health Check:** Pulls your equity/ETF holdings and live/closing LTPs, merges any user-supplied Mutual Fund list, and runs `scripts/portfolio_metrics.ps1` to calculate exact INR totals, concentration (Top-K, HHI, Effective N), position-size buckets, >2% exit-cost flags, corporate-action distortion checks, sector-aware fundamental red flags, and a 3/5/10/15-year Wealth Simulator.
2. **Pre-Buy Gatekeeper ("Should I buy X?"):** Runs any stock idea through 5 gates — sector-aware quality (`ROE`/`ROA`, `P/E` vs. industry, `D/E`, cash flow), valuation + Bull/Bear/Invalidation, ticket-size vs. Groww fee drag, overlap/concentration caps, and a Clean-Slate behavioral check — ending with one clear verdict (`Strong research candidate`, `Watchlist only`, or `Avoid – use a diversified MF instead`).
3. **Cash-Raise / Liquidation Planner ("Sell ₹X"):** Ranks sell candidates in 3 tiers (weak fundamentals/drags → concentration trims & stretched valuations → overlap & liquid ETFs), prioritizes exit-load-free Mutual Funds first, skips sub-₹500 DP-trap dust unless harvesting meaningful losses, reminds you to pause SIPs first, and tracks STCL vs. LTCL tax-loss offsets.
4. **Opportunity Radar:** Screens NSE/BSE stocks, ETFs, and upcoming IPOs using live screeners and outputs thesis, valuation, risks, catalysts, and thesis-invalidation triggers without manufacturing picks.
5. **Daily Briefing & 5-Min Coaching:** Delivers a 6-part market/portfolio briefing and teaches practical investing concepts using your actual holdings.

### Core Guardrails
- **Strictly Read-Only:** Never executes trades or modifies SIPs.
- **No Fabricated Numbers:** Always resolves IST market status first (`resolve_market_time_and_calendar`), distinguishes live vs. closed-market vs. historical data, and computes portfolio math deterministically in PowerShell rather than from rounded broker display strings.
- **Indian Retail Friction & Tax Aware:** Models Groww delivery brokerage (`min(₹20, 0.1%)` with min `lower(₹5, 2.5% of trade value)` + 18% GST), CDSL DP fees (`₹23.60` for sales `>= ₹100`, `₹4.13` waiver `< ₹100`), MF FIFO exit loads, and FY 2026–27 STCG/LTCG & loss set-off rules.

---

## Where to Use It

This repository follows the open **`SKILL.md`** Agent Skills layout:

- **Antigravity (Global — available in every chat):**
  `~/.gemini/config/skills/nse-portfolio-review/`
- **Antigravity (Project / Workspace):**
  `.agents/skills/nse-portfolio-review/`
- **Other `SKILL.md`-compatible clients:**
  Works with **Claude Code**, **Cursor**, **Codex**, or any agent client supporting the `SKILL.md` specification + MCP tool calling.

---

## What Is Required to Use It

### 1. Broker / Market Data Connection
- **Tested Live Integration — Groww MCP Server:** The live tool calls in `SKILL.md` and `references/groww-mcp-playbook.md` use the **Groww MCP** (`resolve_market_time_and_calendar`, `get_equity_portfolio_holdings`, `get_ltp`, `fetch_stocks_fundamental_data`, `fetch_fundamentals_screener`, `fetch_etf_screener`, `fetch_ipo_listings`, etc.).
- **Other Brokers (Zerodha, Upstox, Angel One, INDmoney):** Roughly **70%** of this skill — the 5-Gate Pre-Buy framework, sector-aware quality checks, HHI/concentration limits, corporate-action checks, MF exit-load rules, FY 2026–27 tax logic, and Wealth Simulator — is **broker-agnostic** and works if you supply CSV/screenshots or use another broker MCP. However, live tool names and default delivery fee assumptions (`0.1%` / min `₹5` brokerage, `₹23.60` DP) are tuned for **Groww** (e.g., Zerodha users have `₹0` delivery brokerage and `~₹15.34` DP).

### 2. PowerShell (For Deterministic Portfolio Math)
- **Windows:** Built-in **Windows PowerShell 5.1+** (zero extra dependencies; no Python or Node required).
- **macOS / Linux:** **PowerShell 7+ (`pwsh`)**.

### 3. Mutual Fund Data (Optional, User-Provided)
- Groww MCP currently does **not** support `get_mutualfund_details`. When analyzing combined Stock + MF allocation or planning cash raises, provide a screenshot, CSV, or quick list (`name, invested, current, category`).

---

## Installation

### Option A: Install Globally for Antigravity (Windows PowerShell)
```powershell
git clone https://github.com/bharathraj1614/nse-portfolio-review.git "$HOME\.gemini\config\skills\nse-portfolio-review"
```

### Option B: Install Globally for Antigravity (macOS / Linux)
```bash
git clone https://github.com/bharathraj1614/nse-portfolio-review.git ~/.gemini/config/skills/nse-portfolio-review
```

### Option C: Install into a Project Workspace
```bash
git clone https://github.com/bharathraj1614/nse-portfolio-review.git .agents/skills/nse-portfolio-review
```

---

## Example Prompts

- *"Health check my Groww portfolio"*
- *"Should I buy ₹1,000 of Tata Power?"*
- *"I want to raise ₹1,00,000 from my stocks and mutual funds — list the best candidates"*
- *"An analyst says L&T will hit ₹5,000 — should I keep all my shares?"*
- *"Give me today's Indian market briefing"*

---

## Running the Script & Unit Tests

Run the automated test suite (uses synthetic fixtures in `scripts/tests/`):

```powershell
powershell -ExecutionPolicy Bypass -File "./scripts/tests/run_tests.ps1"
```

Run the metrics script manually on exported holdings + LTP JSONs (accepts multiple LTP files):

```powershell
powershell -ExecutionPolicy Bypass -File "./scripts/portfolio_metrics.ps1" `
  -GrowwHoldingsPath "./holdings.json" `
  -LtpPath "./stocks_ltp.json","./etf_ltp.json" `
  -MutualFundsPath "./mf.json" `
  -MonthlySip 0
```

---

## Customizing Defaults

Default allocation rules (6-month emergency fund check, 60%–80% MF core, 10–15 direct stocks max, `max(₹5,000, 2% of portfolio)` minimum ticket, `10% soft / 15% hard` single-stock cap, `25%` sector cap) live in `references/analysis-frameworks.md` and are explicitly marked as overridable practitioner defaults. Fees and tax rules live in `references/india-friction-and-tax.md` with verification dates and a 90-day re-verification rule.

See `evals/tasks.md` for behavioral test prompts and pass criteria.

## License

MIT License — see [LICENSE](./LICENSE).
