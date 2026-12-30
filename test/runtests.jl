using Test
if Base.find_package("BistRegimeRiskEngine") === nothing
    include(joinpath(@__DIR__, "..", "src", "BISTRegimeRiskEngine.jl"))
end
using .BistRegimeRiskEngine

@testset "BistRegimeRiskEngine.jl" begin
    @test !isempty(names(BistRegimeRiskEngine))
    @testset "MarketData" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("MarketData"))
    end
    @testset "GarchModel" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("GarchModel"))
    end
    @testset "BacktestResult" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("BacktestResult"))
    end
    @testset "RegimeState" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("RegimeState"))
    end
    @testset "ConditionalMetrics" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("ConditionalMetrics"))
    end
    @testset "SimulationResult" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("SimulationResult"))
    end
    @testset "PortfolioAllocation" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("PortfolioAllocation"))
    end
    @testset "EngineReport" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("EngineReport"))
    end
    @testset "fetch_ticker_prices" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("fetch_ticker_prices"))
    end
    @testset "download_data" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("download_data"))
    end
    @testset "clean_data" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("clean_data"))
    end
    @testset "fit_garch_models" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("fit_garch_models"))
    end
    @testset "nearest_correlation_matrix" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("nearest_correlation_matrix"))
    end
    @testset "build_stressed_correlation" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("build_stressed_correlation"))
    end
    @testset "run_kupiec_backtest" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("run_kupiec_backtest"))
    end
    @testset "detect_market_regime" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("detect_market_regime"))
    end
    @testset "project_bounded_weights" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("project_bounded_weights"))
    end
    @testset "optimize_weights" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("optimize_weights"))
    end
    @testset "compute_conditional_metrics" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("compute_conditional_metrics"))
    end
    @testset "simulate_risk" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("simulate_risk"))
    end
    @testset "run_risk_analysis_mode" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("run_risk_analysis_mode"))
    end
    @testset "run_optimization_mode" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("run_optimization_mode"))
    end
    @testset "select_autonomous_universe" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("select_autonomous_universe"))
    end
    @testset "run_construction_mode" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("run_construction_mode"))
    end
    @testset "print_quantiles_and_histogram" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("print_quantiles_and_histogram"))
    end
    @testset "print_report" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("print_report"))
    end
    @testset "save_scenarios_csv" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("save_scenarios_csv"))
    end
    @testset "prompt_mode_choice" begin
        @test isdefined(BistRegimeRiskEngine, Symbol("prompt_mode_choice"))
    end

    @testset "Tempdir & IO Isolation" begin
        mktempdir() do tmpdir
            @test isdir(tmpdir)
            sample_csv = joinpath(tmpdir, "sample.csv")
            write(sample_csv, "date,close\n2026-01-01,100.0\n2026-01-02,102.0\n")
            @test isfile(sample_csv)
        end
    end
end
