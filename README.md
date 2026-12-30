# Regime-Protected Portfolio Optimization & Tail-Risk Engine (BIST 100)

[![Docs](https://img.shields.io/badge/docs-dev-blue.svg)](https://umuttanhediyeler.github.io/bist-regime-risk-engine/dev/)

A quantitative risk management and portfolio optimization framework developed in **Julia** for emerging market equities (Borsa İstanbul - BIST 100). The model integrates **No-Intercept GARCH(1,1)** volatility estimation, **Student-$t$ fat-tailed shocks**, **Poisson jump-diffusion**, **Kupiec POF backtesting**, and an **autonomous volatility regime detector** with Money Market Fund (PPF) cash buffers.

> **Version 5.0 (Idiomatic Refactor):** Restructured into single-responsibility functions with explicit return type annotations, immutable `struct` data containers, English identifiers, and strict separation between computation and `IO` reporting layers.

## Methodology
* **Volatility:** No-Intercept GARCH(1,1) calibrated over a rolling 756-trading-day window.
* **Simulation:** Multi-threaded 250,000-scenario Monte Carlo engine using Cholesky-decomposed stressed correlation matrices, Student-$t$ ($\nu = 6$) innovations, compound Poisson jumps, BIST $\pm 10\%$ daily price limits, and `0.25%` transaction costs.
* **Regime Switching:** Autonomous classification (*Normal*, *Moderate Alarm*, *High Alarm*) based on $3\text{d}/250\text{d}$ and $10\text{d}/250\text{d}$ volatility ratios, GARCH heat, and 5-day cumulative returns.
* **Validation:** 250-day Kupiec POF Likelihood Ratio backtest at 99% confidence.

## Asset Universe & Valuation Scope
Currently, the engine evaluates predefined equity sets fetched live from Yahoo Finance:

* **Baseline Portfolio (Modes 1 & 2):** Fixed 10-stock BIST basket (`ASELS`, `BIMAS`, `TUPRS`, `GARAN`, `KCHOL`, `THYAO`, `ENKAI`, `ENJSA`, `TCELL`, `FROTO`) paired with a `15.21%` Money Market Fund (PPF) cash buffer (`84.79%` equity / `15.21%` cash on a `1,000,000 TL` capital baseline).
* **Candidate Pool (Mode 3):** A curated **50-stock liquid BIST universe** spanning Banking, Holdings, Aviation/Logistics, Telecom/Tech, Construction/REITs, Automotive, Retail/Food, Industrials, and Energy. Only tickers with at least 260 valid daily closing prices are retained during `clean_data()`.

## Autonomous Portfolio Construction Rules (Mode 3)
When creating a new portfolio from the 50-stock pool, the engine determines **both** the target portfolio size ($N$) and stock selection without manual intervention:

1. **Composite Risk-Adjusted Scoring:** Each stock is ranked using:
   $$\text{Score}_i = \frac{\mu_{i,\text{ann}}}{\max(\sigma_{i,\text{GARCH,ann}}, 0.15)} - 0.45 \cdot \bar{\rho}_i - 2.5 \cdot |\text{VaR}_{1\%, i}|$$
   where $\bar{\rho}_i$ is the stock's average residual correlation with the rest of the pool and $|\text{VaR}_{1\%, i}|$ penalizes historical left-tail severity.
2. **Dynamic Portfolio Size ($N \in [6, 15]$):**
   * **Base target by market regime:** `8` stocks in *Normal Regime*, `11` in *Moderate Alarm* (`20%` PPF buffer), and `13` in *High Alarm* (`40%` PPF buffer) to diversify idiosyncratic risk under stress.
   * **Correlation adjustment:** Adds `+2` stocks if average market correlation exceeds `0.45`, or `-1` if below `0.30`.
   * Final size is clamped to `clamp(base_target + corr_adj, 6, min(15, max(6, positive_candidates)))`.
3. **Correlation Deduplication Filter:** Candidate stocks are selected in descending score order while skipping any asset with pairwise residual correlation **`> 0.72`** to an already selected holding. (If fewer than $N$ stocks pass the filter, remaining slots are filled with the highest-scoring unselected stocks.)
4. **Constrained Weight Optimization:** Selected assets are weighted over 45,000 Dirichlet/Gamma-projected iterations maximizing risk-adjusted return net of a concentration penalty ($0.15 \sum w_i^2$), with dynamic min/max single-stock bounds based on $N$.

## Modes
Run via `julia -t 8 src/bist_motor_v5_0.jl` (or `include("src/bist_motor_v5_0.jl")` in REPL):
1. **Portfolio Risk Analysis** - VaR, CVaR, quantile map, histogram, conditional expectations.
2. **Portfolio Optimization** - Constrained weight rebalancing + defensive PPF buffer.
3. **Autonomous Portfolio Construction** - Scans the 50-stock liquid BIST pool and builds a regime-protected portfolio.


## Academic Disclaimer
Developed strictly for academic research and educational purposes in econometrics and quantitative finance. Does **not** constitute investment advice.

See [DISCLAIMER.md](DISCLAIMER.md) for full legal notices, SPK (Turkey) disclosures, and model limitations.

## Installation & Testing
```julia
using Pkg
Pkg.activate(".")
Pkg.instantiate()
Pkg.test()
```

Full API documentation: [Documentation (GitHub Pages)](https://umuttanhediyeler.github.io/bist-regime-risk-engine/dev/)
