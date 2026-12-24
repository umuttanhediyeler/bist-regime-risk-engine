# Regime-Protected Portfolio Optimization & Tail-Risk Engine (BIST 100)

A quantitative risk management and portfolio optimization framework developed in **Julia** for emerging market equities (Borsa İstanbul - BIST 100). The model integrates **No-Intercept GARCH(1,1)** volatility estimation, **Student-$t$ fat-tailed shocks**, **Poisson jump-diffusion**, **Kupiec POF backtesting**, and an **autonomous volatility regime detector** with Money Market Fund (PPF) cash buffers.

## Methodology
* **Volatility:** No-Intercept GARCH(1,1) calibrated over a rolling 756-trading-day window.
* **Simulation:** Multi-threaded 250,000-scenario Monte Carlo engine using Cholesky-decomposed stressed correlation matrices, Student-$t$ ($\nu = 6$) innovations, compound Poisson jumps, BIST $\pm 10\%$ daily price limits, and `0.25%` transaction costs.
* **Regime Switching:** Autonomous classification (*Normal*, *Moderate Alarm*, *High Alarm*) based on $3\text{d}/250\text{d}$ and $10\text{d}/250\text{d}$ volatility ratios, GARCH heat, and 5-day cumulative returns.
* **Validation:** 250-day Kupiec POF Likelihood Ratio backtest at 99% confidence.

## Modes
Run via `julia -t 8 src/bist_motor_v4_5.jl`:
1. **Portfolio Risk Analysis** — VaR, CVaR, quantile map, histogram, conditional expectations.
2. **Portfolio Optimization** — Constrained weight rebalancing + defensive PPF buffer.
3. **Autonomous Portfolio Construction** — Scans a 50-stock liquid BIST pool and builds a regime-protected portfolio.

## Prerequisites & Installation
```julia
using Pkg
Pkg.add(["Downloads", "JSON3", "ARCHModels", "Distributions"])
