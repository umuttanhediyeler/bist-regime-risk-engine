# Contributing to BIST Regime Risk Engine

Thank you for your interest in contributing to **BIST Regime Risk Engine**! As an academic and open-source quantitative finance project built in **Julia**, contributions that improve econometric rigor, code readability, performance, or reproducibility are warmly welcome.

## Code Standards (Idiomatic Julia)

Please follow these conventions when submitting pull requests:
- **Language:** All code, identifiers, docstrings, comments, and PR descriptions must be written in English.
- **Single Responsibility:** Keep functions focused on a single clear task.
- **Type Annotations:** Include both parameter types and explicit return types (e.g., `function f(x::Float64)::Vector{Float64}`).
- **Data Structures:** Prefer immutable `struct` definitions over untyped dictionaries or long tuples for return values.
- **Separation of Concerns:** Keep computation functions pure (no `println` inside numerical routines). Place terminal formatting in `Base.show` or dedicated `IO` reporting functions.

## How to Contribute
1. **Fork** the repository to your own GitHub account.
2. **Clone** your fork and create a feature branch:
   ```bash
   git checkout -b feature/your-feature-name
   
Make your changes and verify that the engine runs cleanly across modes:
Bash
julia --project=. -e 'using Pkg; Pkg.instantiate()'
julia --project=. -t 8 src/bist_motor_v5_0.jl
Commit with a clear, descriptive message and open a Pull Request. All submissions are reviewed manually by the repository maintainer before merging.

Good First Issues & Roadmap Ideas
Expand the liquid BIST candidate pool from 50 to ~80–85 tickers with continuous 3-year data.
Add automated unit tests using Julia's built-in Test standard library (test/runtests.jl).
Add pluggable market data adapters for other exchanges (e.g., S&P 500, DAX).
Expose horizon_days and capital as CLI arguments or a configuration file.

See `README.md` for the legal disclaimer, `examples/run_cli.jl` for CLI usage, and run `Pkg.test()` before submitting changes.
