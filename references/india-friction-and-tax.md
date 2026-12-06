Last verified: 2026-12-06
> **Staleness rule:** If older than 90 days, re-verify fees/tax with `search_web` before quoting.

# India Retail Friction Costs & Capital Gains Tax Reference

> **Disclaimer:** Personal research framework only, not SEBI-registered investment or tax advice. Verify your exact lot dates, ST/LT split, and exit loads in Groww's Tax P&L / Reports and redeem preview screens, and consult a Chartered Accountant for personal ITR filing.

---

## 1. Groww Equity Delivery Fee Model

| Fee Component | Rule / Rate | Notes & Sources |
|---|---|---|
| **Brokerage (Buy & Sell)** | **Rs 20 or 0.1%** of trade value, whichever is lower; minimum brokerage is lower of **Rs 5 or 2.5%** of trade value (SEBI regulatory cap) | Verified on `groww.in` (2026-12-06). Add 18% GST. Default fee numbers target Groww equity delivery; Zerodha (Rs 0 delivery brokerage, ~Rs 15.34 DP) or other broker users should substitute their broker's schedule. |
| **GST** | **18%** on (Brokerage + Exchange Txn + SEBI fees + DP charge) | Applied to service charges. |
| **STT & Statutory Fees** | Small percentage on delivery value (STT ~0.1% on equity delivery; exchange txn, stamp duty on buy, SEBI fees) | Not applicable on Silver/Gold ETFs for STT (verify ETF stamp/txn on contract note). |
| **DP Charge (Sell side only, per ISIN per sell day)** | **Sell value >= Rs 100:** Rs 16.50 (Groww) + Rs 3.50 (CDSL) + 18% GST = **Rs 23.60** *(female: Rs 3.25 CDSL -> **Rs 23.31**)*<br>**Sell value < Rs 100:** Groww Rs 16.50 **waived** -> Rs 3.50 CDSL + 18% GST = **Rs 4.13** *(female: **Rs 3.84**)* | Source: Groww DP charges schedule (verified via web search on 2026-12-06). Charged **once per company (ISIN) per sell day**, NOT per share. |

### Worked Example: The "DP Death Zone" (Rs 100 – Rs 500)
Suppose you bought a stock at Rs 150 and sell it at **Rs 105** (-30% loss):
- Gross sell value: `Rs 105.00`
- DP charge (`>= Rs 100`, waiver lost): `-Rs 23.60`
- Groww brokerage (min Rs 5, capped at 2.5% of trade value + 18% GST): `~ -Rs 3.10`
- STT + exchange/SEBI fees: `~ -Rs 0.15`
- **Total exit cost:** **~Rs 26.85** (**~25.6%** of the Rs 105 sale!) -> net cash ~Rs 78 (-48% real loss).

### Mandatory Friction Rules
1. **Sell-in-One-Shot Rule:** If you decide to sell a stock, sell the **entire planned quantity on the same day** so you pay the Rs 23.60 DP fee once per ISIN, not multiple times.
2. **Dust Protection Rule:** Leave **sub-Rs 500 holdings** untouched unless harvesting a meaningful tax loss, because fixed DP + brokerage fees destroy 5%–26% of proceeds.
3. **Exit-Cost Flag:** Flag any position whose estimated sell cost exceeds **2%** of its current value (`(brokerage_incl_gst + DP) / value > 0.02`).
4. **Ticket-Size Routing:** Direct small investments (`< max(Rs 5,000, 2% of total portfolio)`) into **Direct Mutual Funds** (Rs 0 brokerage, Rs 0 DP charges) instead of single-share stock buys.

---

## 2. Direct Mutual Funds: Exit Loads & SIP Mechanics

- **Transaction charges:** **Rs 0 brokerage** and **Rs 0 DP charges** on Direct Growth Mutual Funds.
- **Exit loads:** Fund-specific and applied **First-In, First-Out (FIFO)** per SIP installment date.
- **Verified scheme examples (as of 2026-12-06):**
  - *ICICI Prudential Commodities Fund (Direct):* **1%** if redeemed/switched within **3 months** of allotment; **Nil** thereafter *(source: third-party fund factsheet summary, re-verify in Groww)*.
  - *Invesco India PSU Equity Fund (Direct):* **Nil** up to 10% of units within **1 year**; **1%** above 10% within **1 year**; **Nil** after 1 year *(source: Invesco AMC)*.
  - *Nippon India Taiwan Equity Fund (Direct):* **1%** if redeemed/switched within **3 months** of allotment; **Nil** thereafter *(source: Nippon India AMC)*.
- **Mandatory Pre-Redemption Checklist:**
  1. **Pause/cancel the active SIP first** so fresh money doesn't auto-debit back into the exiting fund.
  2. Check **Groww's redeem preview** for the exact exit-load-free unit count before confirming.

---

## 3. Indian Capital Gains Tax Reference (FY 2026–27)

> **Act Notice:** Rates below reflect Budget 2024 changes carried into FY 2026–27. Because the **Income-Tax Act, 2025 took effect on 1 April 2026**, **do not cite legacy section numbers** (e.g., 111A / 112A) — always verify current rates if this file is > 90 days old.

| Asset Class | Short-Term Holding | STCG Rate | Long-Term Holding | LTCG Rate & Exemption |
|---|---|---|---|---|
| **Listed Indian Equities & Equity MFs** | `<= 12 months` | **20%** | `> 12 months` | **12.5%** on gains above **Rs 1.25 Lakh / FY** exemption |
| **Listed Gold & Silver ETFs** | `<= 12 months` | **Income Tax Slab Rate** | `> 12 months` | **12.5%** *(no indexation, **NO Rs 1.25L exemption**, no STT)* |
| **International / Overseas MFs** | Verify holding period | Non-equity tax treatment | Verify holding period | Non-equity tax treatment *(re-verify exact FY 26–27 slab/rate rules via `search_web` before quoting)* |

### Loss Set-Off & Carry-Forward Rules
1. **No tax on losses:** Selling at a loss triggers Rs 0 capital gains tax (only brokerage/DP/statutory fees apply).
2. **Short-Term Capital Loss (STCL):** Can be set off against **both STCG and LTCG** in the same financial year.
3. **Long-Term Capital Loss (LTCL):** Can **only** be set off against **LTCG** (cannot offset STCG).
4. **No salary offset:** Capital losses cannot be set off against Salary, House Property, or Business Income.
5. **8-Year Carry Forward:** Unabsorbed capital losses can be carried forward for up to **8 assessment years**, **only if** the ITR (ITR-2 / ITR-3) is filed **on or before the statutory due date**.

*Sources verified 2026-12-06: Groww brokerage/DP schedules, Invesco & Nippon India AMC pages, and Indian FY 2026–27 capital gains summaries via web search.*
