module BistRegimeRiskEngine

include("bist_motor_v5_0.jl")

export MarketData, GarchModel, BacktestResult, RegimeState, ConditionalMetrics,
        SimulationResult, PortfolioAllocation, EngineReport,
        fetch_ticker_prices, download_data, clean_data, fit_garch_models,
        nearest_correlation_matrix, build_stressed_correlation, run_kupiec_backtest,
        detect_market_regime, project_bounded_weights, optimize_weights,
        compute_conditional_metrics, simulate_risk, run_risk_analysis_mode,
        run_optimization_mode, select_autonomous_universe, run_construction_mode,
        print_quantiles_and_histogram, print_report, save_scenarios_csv, prompt_mode_choice

end # module
