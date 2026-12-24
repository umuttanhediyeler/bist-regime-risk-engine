{\rtf1\ansi\ansicpg1254\cocoartf2908
\cocoatextscaling0\cocoaplatform0{\fonttbl\f0\fswiss\fcharset0 Helvetica;}
{\colortbl;\red255\green255\blue255;}
{\*\expandedcolortbl;;}
\paperw11900\paperh16840\margl1440\margr1440\vieww11520\viewh8400\viewkind0
\pard\tx720\tx1440\tx2160\tx2880\tx3600\tx4320\tx5040\tx5760\tx6480\tx7200\tx7920\tx8640\pardirnatural\partightenfactor0

\f0\fs24 \cf0 # Regime-Protected Portfolio Optimization & Tail-Risk Engine (BIST 100)\
\
A quantitative risk management and portfolio optimization framework developed in **Julia** for emerging market equities (Borsa \uc0\u304 stanbul \'97 BIST 100). The model integrates **No-Intercept GARCH(1,1)** volatility estimation, **Student-$t$ fat-tailed shocks**, **Poisson jump-diffusion**, **Kupiec POF backtesting**, and an **autonomous volatility regime detector** with Money Market Fund (PPF) cash buffers.\
\
## Methodology\
* **Volatility:** No-Intercept GARCH(1,1) calibrated over a rolling 756-trading-day window.\
* **Simulation:** Multi-threaded 250,000-scenario Monte Carlo engine using Cholesky-decomposed stressed correlation matrices, Student-$t$ ($\\nu = 6$) innovations, compound Poisson jumps, BIST $\\pm 10\\%$ daily price limits, and `0.25%` transaction costs.\
* **Regime Switching:** Autonomous classification (*Normal*, *Moderate Alarm*, *High Alarm*) based on $3\\text\{d\}/250\\text\{d\}$ and $10\\text\{d\}/250\\text\{d\}$ volatility ratios, GARCH heat, and 5-day cumulative returns.\
* **Validation:** 250-day Kupiec POF Likelihood Ratio backtest at 99% confidence.\
\
## Modes\
Run via `julia -t 8 src/bist_motor_v4_5.jl`:\
1. **Portfolio Risk Analysis** \'97 VaR, CVaR, quantile map, histogram, conditional expectations.\
2. **Portfolio Optimization** \'97 Constrained weight rebalancing + defensive PPF buffer.\
3. **Autonomous Portfolio Construction** \'97 Scans a 50-stock liquid BIST pool and builds a regime-protected portfolio.\
\
## Prerequisites & Installation\
```julia\
using Pkg\
Pkg.add(["Downloads", "JSON3", "ARCHModels", "Distributions"])}