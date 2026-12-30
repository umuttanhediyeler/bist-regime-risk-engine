using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))
using BistRegimeRiskEngine

# Move interactive prompts / CLI entrypoints from main() here.
@info "BistRegimeRiskEngine example loaded" exports=names(BistRegimeRiskEngine)

# Extracted CLI entrypoint from src/bist_motor_v5_0.jl
function main()
    bist_liquid_pool = [
        "ASELS.IS", "BIMAS.IS", "TUPRS.IS", "GARAN.IS", "AKBNK.IS",
        "YKBNK.IS", "ISCTR.IS", "VAKBN.IS", "HALKB.IS", "TSKB.IS",
        "KCHOL.IS", "SAHOL.IS", "DOHOL.IS", "ALARK.IS", "AGHOL.IS",
        "THYAO.IS", "PGSUS.IS", "TAVHL.IS", "CLEBI.IS", "RYSAS.IS",
        "TCELL.IS", "TTKOM.IS", "LOGO.IS",  "MIATK.IS", "ARDYZ.IS",
        "ENKAI.IS", "EKGYO.IS", "TRGYO.IS", "OYAKC.IS", "CIMSA.IS",
        "FROTO.IS", "TOASO.IS", "TTRAK.IS", "DOAS.IS",  "OTKAR.IS",
        "MGROS.IS", "SOKM.IS",  "AEFES.IS", "CCOLA.IS", "ULKER.IS",
        "SISE.IS",  "EREGL.IS", "KRDMD.IS", "PETKM.IS", "SASA.IS",
        "ASTOR.IS", "KONTR.IS", "ENJSA.IS", "AKSEN.IS", "ARCLK.IS"
    ]

    current_tickers = [
        "ASELS.IS", "BIMAS.IS", "TUPRS.IS", "GARAN.IS", "KCHOL.IS",
        "THYAO.IS", "ENKAI.IS", "ENJSA.IS", "TCELL.IS", "FROTO.IS"
    ]
    current_weights = [
        0.07683, 0.14062, 0.11209, 0.05391, 0.08808,
        0.07764, 0.14709, 0.12715, 0.08293, 0.09366
    ]
    capital = 1_000_000.0
    baseline_cash_ratio = 0.15209
    lookback_days = 756

    choice = prompt_mode_choice()

    report, csv_name = if choice == "2"
        run_optimization_mode(current_tickers, current_weights, baseline_cash_ratio, capital, lookback_days), "portfolio_optimization_250k.csv"
    elseif choice == "3"
        run_construction_mode(bist_liquid_pool, capital, lookback_days), "optimum_portfolio_250k.csv"
    else
        run_risk_analysis_mode(current_tickers, current_weights, baseline_cash_ratio, capital, lookback_days), "risk_analysis_250k.csv"
    end

    print_report(stdout, report)

    print("\nExport 250,000 scenarios to Desktop CSV? (y/n): ")
    flush(stdout)
    if lowercase(strip(readline())) in ("y", "yes")
        saved = save_scenarios_csv(report.simulation, csv_name)
        println("✓ Saved CSV: $(saved)")
    end
end

