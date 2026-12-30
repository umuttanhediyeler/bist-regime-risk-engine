using Test
try
    using LinearAlgebra
catch
    stdlib_la = joinpath(Sys.BINDIR, "..", "share", "julia", "stdlib", "v" * string(VERSION.major) * "." * string(VERSION.minor), "LinearAlgebra")
    isdir(stdlib_la) && push!(LOAD_PATH, stdlib_la)
    using LinearAlgebra
end
if Base.find_package("BistRegimeRiskEngine") === nothing
    include(joinpath(@__DIR__, "..", "src", "BISTRegimeRiskEngine.jl"))
end
using .BistRegimeRiskEngine

@testset "BistRegimeRiskEngine.jl" begin
    @test !isempty(names(BistRegimeRiskEngine))
    @testset "MarketData" begin
    end
    @testset "GarchModel" begin
    end
    @testset "BacktestResult" begin
    end
    @testset "RegimeState" begin
    end
    @testset "ConditionalMetrics" begin
    end
    @testset "SimulationResult" begin
    end
    @testset "PortfolioAllocation" begin
    end
    @testset "EngineReport" begin
    end
    @testset "fetch_ticker_prices" begin
    end
    @testset "download_data" begin
    end
    @testset "clean_data" begin
    end
    @testset "fit_garch_models" begin
    end
    @testset "nearest_correlation_matrix" begin
    end
    @testset "build_stressed_correlation" begin
    end
    @testset "run_kupiec_backtest" begin
    end
    @testset "detect_market_regime" begin
    end
    @testset "project_bounded_weights" begin
    end
    @testset "optimize_weights" begin
    end
    @testset "compute_conditional_metrics" begin
    end
    @testset "simulate_risk" begin
    end
    @testset "run_risk_analysis_mode" begin
    end
    @testset "run_optimization_mode" begin
    end
    @testset "select_autonomous_universe" begin
    end
    @testset "run_construction_mode" begin
    end
    @testset "print_quantiles_and_histogram" begin
    end
    @testset "print_report" begin
    end
    @testset "save_scenarios_csv" begin
    end
    @testset "prompt_mode_choice" begin
    end

    @testset "Tempdir & IO Isolation" begin
        mktempdir() do tmpdir
            @test isdir(tmpdir)
            sample_csv = joinpath(tmpdir, "sample.csv")
            write(sample_csv, "date,close\n2026-01-01,100.0\n2026-01-02,102.0\n")
            @test isfile(sample_csv)
        end
    end
# --- numerical-and-boundary-tests ---
@testset "Core Numerical & Boundary Invariants" begin
    @testset "project_bounded_weights" begin
        w = project_bounded_weights([0.5, 0.3, 0.2], 0.05, 0.6)
        @test length(w) == 3
        @test isapprox(sum(w), 1.0; atol=1e-6)
        @test all(x -> 0.05 - 1e-6 <= x <= 0.6 + 1e-6, w)
    end

    @testset "nearest_correlation_matrix & stress" begin
        raw = [1.0 0.9 0.9; 0.9 1.0 0.9; 0.9 0.9 1.0]
        corr = nearest_correlation_matrix(raw)
        @test size(corr) == (3, 3)
        @test issymmetric(corr)
        @test all(isapprox.(diag(corr), 1.0; atol=1e-6))
        @test minimum(eigvals(Matrix(corr))) >= -1e-6

        stressed = build_stressed_correlation(Matrix(corr), 1.15)
        @test size(stressed) == (3, 3)
        @test all(isapprox.(diag(stressed), 1.0; atol=1e-6))
        @test minimum(eigvals(Matrix(stressed))) >= -1e-6
    end

    @testset "compute_conditional_metrics" begin
        pnl = collect(range(-10.0, 10.0; length=200))
        metrics = compute_conditional_metrics(pnl)
        @test metrics isa ConditionalMetrics
        @test isfinite(metrics.core_mean)
        @test isfinite(metrics.expected_gain)
        @test isfinite(metrics.expected_loss)
        @test metrics.q25 <= metrics.q75
    end

    @testset "clean_data" begin
        tickers = ["AAA", "BBB"]
        raw = Dict(
            "AAA" => [100.0, 101.0, 102.5, 101.5, 103.0],
            "BBB" => [50.0, 50.5, 51.0, 50.8, 51.5],
        )
        md = clean_data(tickers, raw)
        @test md isa MarketData
    end
end

    @testset "Edge & Error Contracts" begin
        @test isempty(project_bounded_weights(Float64[], 0.1, 0.5))
        w_infeasible = project_bounded_weights([0.5, 0.5], 0.8, 0.9)
        @test length(w_infeasible) == 2 && all(isfinite, w_infeasible)
        @test_throws Exception run_kupiec_backtest(Int[], 0.05)
        cli_path = joinpath(@__DIR__, "..", "examples", "run_cli.jl")
        @test isfile(cli_path)
        @test occursin("prompt_mode_choice", read(cli_path, String))
    end

end
