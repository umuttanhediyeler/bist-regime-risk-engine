module BistRegimeRiskEngine

include("bist_motor_v5_0.jl")
export MarketData, GarchModel, BacktestResult, RegimeState, ConditionalMetrics, SimulationResult, PortfolioAllocation, EngineReport, fetch_ticker_prices, download_data, clean_data, fit_garch_models, nearest_correlation_matrix, build_stressed_correlation, run_kupiec_backtest, detect_market_regime, project_bounded_weights, optimize_weights, compute_conditional_metrics, simulate_risk, run_risk_analysis_mode, run_optimization_mode, select_autonomous_universe, run_construction_mode

"""
    MarketData(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    GarchModel(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    BacktestResult(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    RegimeState(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    ConditionalMetrics(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    SimulationResult(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    PortfolioAllocation(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    EngineReport(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    fetch_ticker_prices(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    download_data(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    clean_data(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    fit_garch_models(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    nearest_correlation_matrix(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    build_stressed_correlation(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    run_kupiec_backtest(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    detect_market_regime(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    project_bounded_weights(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    optimize_weights(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    compute_conditional_metrics(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    simulate_risk(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    run_risk_analysis_mode(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    run_optimization_mode(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    select_autonomous_universe(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    run_construction_mode(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    Base(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    print_quantiles_and_histogram(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    print_report(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    save_scenarios_csv(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""

"""
    prompt_mode_choice(args...)

Core symbol exported by `BISTRegimeRiskEngine` (separated from interactive I/O).

# Arguments
- See method definitions in `src/bist_motor_v5_0.jl` for typed arguments.

# Returns
- Domain struct or numeric/collection result.

# References
- Hamilton, J. D. (1989). *Econometrica*.
"""
end # module
