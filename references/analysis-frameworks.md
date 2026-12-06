Last verified: 2026-12-06
> **Staleness rule:** If older than 90 days, re-verify benchmark/regulatory definitions with `search_web` before quoting.

# Investment Analysis Frameworks & Behavioral Guardrails

> **Defaults Notice:** Numeric thresholds below are **practitioner best-practice defaults; user may override** based on personal risk tolerance, time horizon, and external assets.

---

## 1. Foundation & Portfolio Allocation Defaults

- **Emergency Fund Gate (Ask First — Never Assume):** Maintain **6 months of essential expenses** outside equity (savings/liquid/sweep FD) before taking equity risk. Always ask; never assume spare capital exists.
- **Core Equity Anchor:** **60%–80%** of total equity wealth in broad, low-cost diversified funds (Nifty 50 / Nifty Total Market Index, Flexi-Cap, Large-Cap, or Multi-Cap Direct MFs).
- **Direct Stock Sleeve:**
  - **Stock count:** **10–15 names max** (avoid "stock-collector" clutter).
  - **Target position weight:** **3%–8%** of total portfolio (stocks + MFs combined).
  - **Minimum initial ticket:** `max(Rs 5,000, 2% of total portfolio)` to keep fixed brokerage + DP fees well under 1%.
- **Concentration & Asset Caps (on Combined Stocks + MFs):**
  - **Single stock:** **10% soft cap / 15% hard cap**. Above 15%, propose a tax-aware trim at the next review.
  - **Single sector:** **<= 25%** (combining direct stocks + sectoral MFs).
  - **Thematic / sectoral MFs:** **<= 10%** of total portfolio combined.
  - **Small-cap exposure (stocks + small-cap MFs):** **<= 25%–30%** combined.
  - **Precious metals (Gold + Silver):** **5%–10%** combined, with **Silver at most 1/3** of that metals sleeve due to higher volatility and industrial cyclicality.
- **Rebalancing Cadence:** Review **quarterly**, rebalance **annually** or when an allocation drifts by **> 5 percentage points**.

---

## 2. Sector-Aware Quality & Valuation Gates

Never apply one rigid ratio across every sector:

| Sector Type | Primary Quality Metrics | Valuation Lens | Automatic Red Flags |
|---|---|---|---|
| **Non-Financials** *(Consumer, IT, Pharma, Capital Goods, Mfg)* | `ROE / ROCE > 15%`, `D/E < 1.0` *(Utilities/Infra `< 2.0`)*, `OCF / PAT > 0.7` | P/E vs. Industry P/E & own history; `PEG < 1.5` rough guide | Negative ROE; `P/E > 60x` without matching earnings growth; `D/E > 2.0`; high promoter pledge |
| **Banks & NBFCs** | `ROA > 1.0%`, `ROE > 12%`, asset-quality trend *(ignore D/E — debt is raw material)* | `P/B` relative to ROE & peer banks; `P/E` vs. Industry | Rising NPAs / credit stress; stretched `P/B` with falling ROA |
| **Cyclicals & Commodities** *(Metals, Cement, Energy, Broking)* | Through-cycle ROE, balance-sheet resilience (`D/E`), cost position | **`P/B` and through-cycle earnings** *(Warning: a **low P/E at a cycle peak** often signals peak earnings, not cheapness!)* | Buying near cycle peaks on trailing P/E; high debt into a downturn |

### Market-Cap & Sector Labeling Rules
- **Market Cap:** Official SEBI/AMFI tiers are **rank-based** (Top 100 = Large Cap, 101–250 = Mid Cap, 251+ = Small Cap). Use `market_cap_category` from Groww's screener when available; if using rupee cutoffs (`>90k Cr`, `25k–90k Cr`, `<25k Cr`), explicitly label them **"approximate"**.
- **Sectors:** Groww `fetch_stocks_fundamental_data` does not return a readable sector name (`fetch_fundamentals_screener` only returns opaque `sector_code` IDs). Always label grouped sectors **"model-classified"**.

---

## 3. Corporate-Action Distortion Check (Mandatory)

Before labeling any holding a "big winner" or "deep loser" based on Groww's `average_price` and `p&l_percent`:
- Check `corporate_action_additional_quantity` in holdings and consider recent **demergers, stock splits, bonus issues, or rights entitlements**.
- **Real example:** In the Tata Motors demerger, how cost basis was split between `TMPV` and `TMCV` caused `TMCV` to display `+101%` and `TMPV` to display `-36.7%` — making raw broker P&L% misleading as a standalone judgment of business performance.

---

## 4. Pre-Buy 5-Gate Checklist ("Should I Buy X?")

Run every buy idea through all 5 gates in order:
1. **Business & Sector-Appropriate Quality:** Pull fundamentals via Groww MCP (`view: "fundamentals"` or `"stats_only"`). Check the 3 core numbers for that sector + cash flow.
2. **Valuation & Explicit Invalidation:** Compare P/E & P/B to Industry P/E and quality. Write a crisp 3-line block:
   - **Bull Case** (what drives upside)
   - **Bear Case** (what goes wrong)
   - **What Would Invalidate This Thesis** (measurable trigger to exit/reassess)
3. **Ticket Size & Friction Gate:** Check intended buy amount against `max(Rs 5,000, 2% of total portfolio)` and run the `> 2%` round-trip friction warning (`india-friction-and-tax.md`).
4. **Portfolio Overlap & Concentration Cap:** Check if the stock duplicates existing stocks or MFs (e.g., PSU/Infra/Bank overlap) and verify post-buy weight stays under the **10% soft / 15% hard cap**.
5. **Behavioral Check:**
   - **Clean-Slate Test:** *"If I held this amount in cash today, would I buy this stock at today's price — or am I anchoring/averaging down?"*
   - **Brokerage-Target Skepticism:** Treat analyst price targets (e.g., "Bank X says Rs 5,000") as 12-month conditional opinions, never guarantees.
   - **Hype / Late-Cycle Check:** Flag crowded themes (metals, PSUs, semis, silver) after sharp run-ups.

### Mandatory Output Verdict (Pick Exactly One)
- **`Strong research candidate`** — Passes quality, valuation, ticket size, and portfolio-fit gates *(still requires user confirmation & own diligence; never a guaranteed buy)*.
- **`Watchlist only`** — Good business, but stretched valuation, cycle risk, or portfolio concentration/overlap blocks buying right now.
- **`Avoid – use a diversified MF instead`** — Fails fundamental quality, carries unacceptable risk, or ticket size is too small for direct equity on Groww.

---

## 5. Portfolio Concentration & Risk Diagnostics

- **HHI (Herfindahl-Hirschman Index):** Sum of squared portfolio weights ($\sum w_i^2$).
- **Effective N (`1 / HHI`):** How many equal-weighted holdings your portfolio *actually* behaves like (e.g., 45 holdings with `LT` at 39% gives Effective N ~ `5.56` — high clutter, low real diversification).
- **Always interpret equity-only HHI cautiously** if the user holds significant Mutual Funds; compute **both** direct-only and combined Stock + MF metrics whenever MF data is provided.
