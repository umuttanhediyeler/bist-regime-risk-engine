using Downloads
using JSON3
using ARCHModels
using Distributions
try
    @eval using LinearAlgebra
catch
    stdlib_dir = joinpath(Sys.BINDIR, "..", "share", "julia", "stdlib", "v" * string(VERSION.major) * "." * string(VERSION.minor), "LinearAlgebra")
    isdir(stdlib_dir) && push!(LOAD_PATH, stdlib_dir)
    @eval using LinearAlgebra
end
try
    @eval using Statistics
catch
    stdlib_dir = joinpath(Sys.BINDIR, "..", "share", "julia", "stdlib", "v" * string(VERSION.major) * "." * string(VERSION.minor), "Statistics")
    isdir(stdlib_dir) && push!(LOAD_PATH, stdlib_dir)
    @eval using Statistics
end
try
    @eval using Dates
catch
    stdlib_dir = joinpath(Sys.BINDIR, "..", "share", "julia", "stdlib", "v" * string(VERSION.major) * "." * string(VERSION.minor), "Dates")
    isdir(stdlib_dir) && push!(LOAD_PATH, stdlib_dir)
    @eval using Dates
end
try
    @eval using Random
catch
    stdlib_dir = joinpath(Sys.BINDIR, "..", "share", "julia", "stdlib", "v" * string(VERSION.major) * "." * string(VERSION.minor), "Random")
    isdir(stdlib_dir) && push!(LOAD_PATH, stdlib_dir)
    @eval using Random
end
try
    @eval using DelimitedFiles
catch
    stdlib_dir = joinpath(Sys.BINDIR, "..", "share", "julia", "stdlib", "v" * string(VERSION.major) * "." * string(VERSION.minor), "DelimitedFiles")
    isdir(stdlib_dir) && push!(LOAD_PATH, stdlib_dir)
    @eval using DelimitedFiles
end
# =============================================================================
# 1. DATA STRUCTURES (STRUCTS)
# =============================================================================

"""
    MarketData

Aligned BIST equity dataset returned by `clean_data` (`tickers`, `returns` matrix, latest `prices`).
"""
struct MarketData
    tickers::Vector{String}
    returns::Matrix{Float64}
    prices::Vector{Float64}
end

"""
    GarchModel

Fitted No-Intercept GARCH(1,1) parameters (`mu`, `omega`, `alpha`, `beta`, `last_variance`, `cond_vol_series`).
"""
struct GarchModel
    mu::Float64
    omega::Float64
    alpha::Float64
    beta::Float64
    last_variance::Float64
    cond_vol_series::Vector{Float64}
end

"""
    BacktestResult

Kupiec POF VaR backtest summary (`test_days`, `expected_violations`, `actual_violations`, `lr_stat`, `p_value`, `passed`).
"""
struct BacktestResult
    test_days::Int
    expected_violations::Float64
    actual_violations::Int
    lr_stat::Float64
    p_value::Float64
    passed::Bool
end

"""
    RegimeState

Detected volatility regime (`label`, `switch_status`), stress multipliers, PPF `buffer_ratio`, and diagnostic ratios.
"""
struct RegimeState
    label::String
    switch_status::String
    vol_multiplier::Float64
    jump_probability::Float64
    corr_multiplier::Float64
    buffer_ratio::Float64
    vol_ratio_3d::Float64
    vol_ratio_10d::Float64
    garch_heat::Float64
    return_5d::Float64
end

"""
    ConditionalMetrics

Conditional gain/loss and interquartile distribution metrics (`expected_gain`, `expected_loss`, `payoff_ratio`, `q25`, `q75`, `core_mean`).
"""
struct ConditionalMetrics
    expected_gain::Float64
    expected_loss::Float64
    payoff_ratio::Float64
    q25::Float64
    q75::Float64
    core_mean::Float64
end

"""
    SimulationResult

Monte Carlo tail-risk output (`net_pnl`, `terminal_values`, `var_amount`, `cvar_amount`, `win_probability`, `conditional`).
"""
struct SimulationResult
    net_pnl::Vector{Float64}
    terminal_values::Vector{Float64}
    capital::Float64
    horizon_days::Int
    var_amount::Float64
    var_ratio::Float64
    cvar_amount::Float64
    cvar_ratio::Float64
    worst_loss::Float64
    best_gain::Float64
    expected_pnl::Float64
    win_probability::Float64
    conditional::ConditionalMetrics
end

"""
    PortfolioAllocation

Lot-level allocation (`tickers`, `prices`, `lots`, `values`, `equity_weights`, `total_weights`, `cash_buffer`, `cash_ratio`, `scores`).
"""
struct PortfolioAllocation
    tickers::Vector{String}
    prices::Vector{Float64}
    lots::Vector{Int}
    values::Vector{Float64}
    equity_weights::Vector{Float64}
    total_weights::Vector{Float64}
    cash_buffer::Float64
    cash_ratio::Float64
    scores::Vector{Float64}
end

"""
    EngineReport

Top-level report returned by engine modes combining `backtest`, `regime`, `simulation`, and optional `allocation`.
"""
struct EngineReport
    mode_title::String
    backtest::BacktestResult
    regime::RegimeState
    simulation::SimulationResult
    allocation::Union{PortfolioAllocation, Nothing}
    baseline_simulation::Union{SimulationResult, Nothing}
    previous_weights::Union{Vector{Float64}, Nothing}
    avg_market_corr::Union{Float64, Nothing}
end

# =============================================================================
# 2. DATA INGESTION & CLEANING
# =============================================================================

"""
    fetch_ticker_prices(ticker::String, start_unix::Int, end_unix::Int, headers::Vector{Pair{String, String}})::Vector{Float64}

Fetch historical closing prices for a single ticker over a Unix timestamp range.
"""
function fetch_ticker_prices(ticker::String, start_unix::Int, end_unix::Int, headers::Vector{Pair{String, String}})::Vector{Float64}
    url = "https://query1.finance.yahoo.com/v8/finance/chart/$(ticker)?period1=$(start_unix)&period2=$(end_unix)&interval=1d"
    io = IOBuffer()
    Downloads.download(url, io; headers=headers)
    payload = JSON3.read(String(take!(io)))
    raw_closes = payload.chart.result[1].indicators.quote[1].close
    return Float64[Float64(x) for x in raw_closes if !isnothing(x)]
end

"""
    download_data(tickers::Vector{String}, lookback_days::Int)::Dict{String,

Download raw closing price series for multiple tickers across a lookback window.
"""
function download_data(tickers::Vector{String}, lookback_days::Int)::Dict{String, Vector{Float64}}
    end_unix = round(Int, datetime2unix(now()))
    start_unix = round(Int, datetime2unix(now() - Day(round(Int, lookback_days * 1.6))))
    headers = ["User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)"]

    raw_series = Dict{String, Vector{Float64}}()
    for ticker in tickers
        try
            prices = fetch_ticker_prices(ticker, start_unix, end_unix, headers)
            if length(prices) >= 260
                raw_series[ticker] = prices[max(1, end - lookback_days):end]
            end
        catch
            # Skip tickers with missing data or symbol changes
        end
        sleep(0.06)
    end
    return raw_series
end

"""
    clean_data(tickers::Vector{String}, raw_series::Dict{String, Vector{Float64}})::MarketData

Align, validate, and clean raw ticker price series into a `MarketData` struct.
"""
function clean_data(tickers::Vector{String}, raw_series::Dict{String, Vector{Float64}})::MarketData
    valid_tickers = [t for t in tickers if haskey(raw_series, t)]
    isempty(valid_tickers) && error("No valid price series could be retrieved.")

    min_len = minimum(length(raw_series[t]) for t in valid_tickers)
    price_matrix = hcat([raw_series[t][end - min_len + 1:end] for t in valid_tickers]...)
    last_prices = Float64[raw_series[t][end] for t in valid_tickers]
    log_returns = diff(log.(price_matrix), dims=1)

    return MarketData(valid_tickers, log_returns, last_prices)
end

# =============================================================================
# 3. ECONOMETRIC CALIBRATION & CORRELATION
# =============================================================================

"""
    fit_garch_models(returns::Matrix{Float64})::Tuple{Vector{GarchModel},

Fit GARCH(1,1) models per asset column and return models plus conditional volatilities.
"""
function fit_garch_models(returns::Matrix{Float64})::Tuple{Vector{GarchModel}, Matrix{Float64}}
    n_assets = size(returns, 2)
    models = Vector{GarchModel}(undef, n_assets)
    std_residuals = similar(returns)

    for i in 1:n_assets
        pct_returns = returns[:, i] .* 100.0
        fitted = fit(GARCH{1, 1}, pct_returns; meanspec=NoIntercept)
        params = coef(fitted)

        omega = clamp(params[1] / 10000.0, 1e-7, 1e-4)
        alpha = clamp(params[2], 0.02, 0.15)
        beta = clamp(params[3], 0.60, 0.96 - alpha)
        mu = clamp(mean(returns[:, i]), -0.001, 0.0008)

        cond_vol = volatilities(fitted) ./ 100.0
        last_var = clamp(cond_vol[end]^2, 1e-6, 0.0025)

        models[i] = GarchModel(mu, omega, alpha, beta, last_var, cond_vol)
        std_residuals[:, i] = (returns[:, i] .- mu) ./ cond_vol
    end

    return models, std_residuals
end

"""
    nearest_correlation_matrix(mat::Matrix{Float64})::Symmetric{Float64,

Project a symmetric matrix onto the nearest valid correlation matrix.
"""
function nearest_correlation_matrix(mat::Matrix{Float64})::Symmetric{Float64, Matrix{Float64}}
    eig = eigen(Symmetric(mat))
    clipped_vals = max.(eig.values, 1e-5)
    reconstructed = eig.vectors * Diagonal(clipped_vals) * eig.vectors'
    inv_std = 1.0 ./ sqrt.(diag(reconstructed))
    return Symmetric((inv_std .* reconstructed) .* inv_std')
end

"""
    build_stressed_correlation(normal_corr::Matrix{Float64}, multiplier::Float64)::Symmetric{Float64,

Scale off-diagonal correlations by `multiplier` and re-project to PSD.
"""
function build_stressed_correlation(normal_corr::Matrix{Float64}, multiplier::Float64)::Symmetric{Float64, Matrix{Float64}}
    stressed = clamp.(normal_corr .* multiplier, -0.98, 0.98)
    stressed[diagind(stressed)] .= 1.0
    return nearest_correlation_matrix(stressed)
end

# =============================================================================
# 4. BACKTESTING & REGIME DETECTION
# =============================================================================

"""
    run_kupiec_backtest(returns, weights, models; ...) -> BacktestResult

Evaluate 99% VaR calibration via the Kupiec Proportion of Failures (POF) likelihood-ratio test.
"""
function run_kupiec_backtest(
    returns::Matrix{Float64},
    weights::Vector{Float64},
    models::Vector{GarchModel},
    normal_corr::Matrix{Float64};
    test_days::Int = 250,
    confidence::Float64 = 0.99
)::BacktestResult
    total_days = size(returns, 1)
    n_test = min(test_days, total_days - 10)
    start_idx = total_days - n_test + 1
    z_crit = quantile(Normal(0, 1), 1.0 - confidence)
    violations = 0

    for t in start_idx:total_days
        port_ret = dot(weights, returns[t, :])
        vols = [m.cond_vol_series[t - 1] for m in models]
        D = Diagonal(vols)
        cov_t = D * normal_corr * D
        port_vol = sqrt(weights' * cov_t * weights)
        var_threshold = z_crit * port_vol * 1.15
        if port_ret < var_threshold
            violations += 1
        end
    end

    p = 1.0 - confidence
    p_hat = violations / n_test

    lr_stat = if violations == 0
        -2.0 * (n_test * log(1.0 - p))
    elseif violations == n_test
        -2.0 * (n_test * log(p))
    else
        log_null = (n_test - violations) * log(1.0 - p) + violations * log(p)
        log_alt = (n_test - violations) * log(1.0 - p_hat) + violations * log(p_hat)
        -2.0 * (log_null - log_alt)
    end

    p_val = 1.0 - cdf(Chisq(1), lr_stat)
    return BacktestResult(n_test, round(n_test * p, digits=1), violations, round(lr_stat, digits=3), round(p_val, digits=3), lr_stat < 3.841)
end

"""
    detect_market_regime(returns::Matrix{Float64}, weights::Vector{Float64}, models::Vector{GarchModel})::RegimeState

Classify current market regime from weighted returns and GARCH models.
"""
function detect_market_regime(returns::Matrix{Float64}, weights::Vector{Float64}, models::Vector{GarchModel})::RegimeState
    port_series = returns * weights
    vol_250d = std(port_series[end - 250:end])
    vol_ratio_3d = std(port_series[end - 2:end]) / vol_250d
    vol_ratio_10d = std(port_series[end - 9:end]) / vol_250d

    garch_ratios = [sqrt(m.last_variance) / median(m.cond_vol_series) for m in models]
    garch_heat = dot(weights, garch_ratios)
    return_5d = sum(port_series[end - 4:end])

    if vol_ratio_3d > 1.50 || return_5d < -0.065 || (vol_ratio_10d > 1.35 && garch_heat > 1.25)
        return RegimeState("HIGH ALARM — Severe Volatility / Sell-Off Pressure", "ON (HIGH ALARM)", 1.35, 0.045, 1.25, 0.40, vol_ratio_3d, vol_ratio_10d, garch_heat, return_5d)
    elseif vol_ratio_3d > 1.20 || vol_ratio_10d > 1.15 || garch_heat > 1.15 || return_5d < -0.035
        return RegimeState("MODERATE ALARM — Elevated Volatility / Compression", "SEMI-ON (MODERATE ALARM)", 1.18, 0.025, 1.20, 0.20, vol_ratio_3d, vol_ratio_10d, garch_heat, return_5d)
    else
        return RegimeState("NORMAL REGIME — Balanced Market Volatility", "OFF (NORMAL REGIME)", 1.00, 0.015, 1.15, 0.00, vol_ratio_3d, vol_ratio_10d, garch_heat, return_5d)
    end
end

# =============================================================================
# 5. OPTIMIZATION & MONTE CARLO SIMULATION
# =============================================================================

"""
    project_bounded_weights(raw_w::Vector{Float64}, min_w::Float64, max_w::Float64)::Vector{Float64}

Project raw weights onto the simplex subject to `[min_w, max_w]` bounds.
"""
function project_bounded_weights(raw_w::Vector{Float64}, min_w::Float64, max_w::Float64)::Vector{Float64}
    w = copy(raw_w)
    for _ in 1:15
        w = clamp.(w, min_w, max_w)
        diff = 1.0 - sum(w)
        abs(diff) < 1e-9 && break
        eligible = diff > 0 ? findall(x -> x < max_w - 1e-9, w) : findall(x -> x > min_w + 1e-9, w)
        isempty(eligible) && break
        w[eligible] .+= diff / length(eligible)
    end
    return w ./ sum(w)
end

"""
    optimize_weights(returns, models, corr, regime; ...) -> Vector{Float64}

Optimize bounded simplex weights maximizing risk-adjusted return net of concentration penalties.
"""
function optimize_weights(
    models::Vector{GarchModel},
    stressed_corr::Symmetric{Float64, Matrix{Float64}},
    initial_w::Vector{Float64};
    iterations::Int = 45_000
)::Vector{Float64}
    n = length(initial_w)
    min_w = min(0.03, 0.60 / n)
    max_w = max(0.18, min(0.28, 1.80 / n))

    vols = [sqrt(m.last_variance) for m in models]
    mus = [m.mu for m in models]
    D = Diagonal(vols)
    cov_mat = D * stressed_corr * D

    inv_cov = pinv(Matrix(cov_mat))
    w_minvar = max.(inv_cov * ones(n), 0.0)
    w_minvar ./= sum(w_minvar)

    objective(w::Vector{Float64}) = (dot(w, mus) * 252.0) - 2.4 * (sqrt(w' * cov_mat * w) * sqrt(252.0)) - 0.15 * sum(w .^ 2)

    best_w = copy(initial_w)
    best_score = objective(best_w)

    for k in 1:iterations
        candidate = k == 1 ? w_minvar : begin
            g = rand(Gamma(1.5, 1.0), n)
            g ./ sum(g)
        end
        projected = project_bounded_weights(candidate, min_w, max_w)
        score = objective(projected)
        if score > best_score
            best_score = score
            best_w = projected
        end
    end

    return best_w
end

"""
    compute_conditional_metrics(net_pnl::Vector{Float64})::ConditionalMetrics

Compute VaR and CVaR/ES summary statistics from a net P&L vector.
"""
function compute_conditional_metrics(net_pnl::Vector{Float64})::ConditionalMetrics
    gains = filter(x -> x > 0.0, net_pnl)
    losses = filter(x -> x < 0.0, net_pnl)
    exp_gain = isempty(gains) ? 0.0 : mean(gains)
    exp_loss = isempty(losses) ? 0.0 : mean(losses)
    payoff = exp_loss < 0.0 ? exp_gain / abs(exp_loss) : Inf

    q25 = quantile(net_pnl, 0.25)
    q75 = quantile(net_pnl, 0.75)
    core_mean = mean(filter(x -> q25 <= x <= q75, net_pnl))

    return ConditionalMetrics(exp_gain, exp_loss, payoff, q25, q75, core_mean)
end

"""
    simulate_risk(returns, weights, models, corr, regime; ...) -> SimulationResult

Run multi-threaded Monte Carlo tail-risk simulation with Student-t shocks, Poisson jumps, and BIST limits.
"""
function simulate_risk(
    models::Vector{GarchModel},
    regime::RegimeState,
    stressed_corr::Symmetric{Float64, Matrix{Float64}},
    equity_weights::Vector{Float64},
    cash_ratio::Float64,
    capital::Float64;
    horizon_days::Int = 3,
    n_scenarios::Int = 250_000,
    confidence::Float64 = 0.99,
    ppf_annual_rate::Float64 = 0.45
)::SimulationResult
    n_assets = length(equity_weights)
    L_chol = cholesky(stressed_corr).L
    df = 6.0
    chi_dist = Chisq(df)
    jump_count_dist = Poisson(regime.jump_probability)
    jump_size_dist = Normal(-0.025, 0.015)

    floor_log = log(0.90)
    ceil_log = log(1.10)
    tx_cost = 0.0025
    ppf_factor = (1.0 + ppf_annual_rate)^(horizon_days / 252.0)

    terminal_values = zeros(Float64, n_scenarios)

    Threads.@threads for s in 1:n_scenarios
        curr_var = [m.last_variance * (regime.vol_multiplier^2) for m in models]
        cum_log_ret = zeros(Float64, n_assets)

        for _ in 1:horizon_days
            z_corr = L_chol * randn(n_assets)
            t_shock = z_corr .* sqrt((df - 2.0) / rand(chi_dist))
            n_jumps = rand(jump_count_dist)
            market_jump = n_jumps > 0 ? sum(rand(jump_size_dist, n_jumps)) : 0.0

            for i in 1:n_assets
                m = models[i]
                eps = sqrt(curr_var[i]) * t_shock[i]
                raw_r = (m.mu - 0.5 * curr_var[i]) + eps + market_jump
                cum_log_ret[i] += clamp(raw_r, floor_log, ceil_log)
                curr_var[i] = clamp(m.omega + m.alpha * (eps^2) + m.beta * curr_var[i], 1e-6, 0.0064)
            end
        end

        equity_net = capital * dot(equity_weights, exp.(cum_log_ret)) * (1.0 - tx_cost)
        cash_net = (capital * cash_ratio) * ppf_factor
        terminal_values[s] = equity_net + cash_net
    end

    net_pnl = terminal_values .- capital
    alpha = 1.0 - confidence
    var_amt = -quantile(net_pnl, alpha)
    cvar_amt = -mean(filter(x -> x <= -var_amt, net_pnl))
    cond = compute_conditional_metrics(net_pnl)

    return SimulationResult(
        net_pnl, terminal_values, capital, horizon_days,
        var_amt, (var_amt / capital) * 100.0,
        cvar_amt, (cvar_amt / capital) * 100.0,
        -minimum(net_pnl), maximum(net_pnl),
        mean(net_pnl), count(x -> x > 0.0, net_pnl) / n_scenarios * 100.0,
        cond
    )
end

# =============================================================================
# 6. MODE WORKFLOWS (PURE COMPUTATION — NO PRINTING)
# =============================================================================

"""
    run_risk_analysis_mode(data, weights, capital; ...) -> EngineReport

Execute Mode 1 (Portfolio Risk Analysis): GARCH fitting, regime detection, Kupiec backtest, and VaR/CVaR simulation.
"""
function run_risk_analysis_mode(
    tickers::Vector{String},
    equity_weights_within::Vector{Float64},
    cash_ratio::Float64,
    capital::Float64,
    lookback_days::Int;
    horizon_days::Int = 3
)::EngineReport
    raw = download_data(tickers, lookback_days)
    data = clean_data(tickers, raw)
    models, residuals = fit_garch_models(data.returns)
    normal_corr = cor(residuals)

    backtest = run_kupiec_backtest(data.returns, equity_weights_within, models, normal_corr)
    regime = detect_market_regime(data.returns, equity_weights_within, models)
    stressed_corr = build_stressed_correlation(normal_corr, regime.corr_multiplier)

    scaled_w = equity_weights_within .* (1.0 - cash_ratio)
    sim = simulate_risk(models, regime, stressed_corr, scaled_w, cash_ratio, capital; horizon_days=horizon_days)

    return EngineReport("PORTFOLIO RISK ANALYSIS (V5.0 - MODE 1)", backtest, regime, sim, nothing, nothing, nothing, nothing)
end

"""
    run_optimization_mode(data, weights, capital; ...) -> EngineReport

Execute Mode 2 (Portfolio Optimization): constrained weight rebalancing with regime-driven PPF cash buffer.
"""
function run_optimization_mode(
    tickers::Vector{String},
    equity_weights_within::Vector{Float64},
    baseline_cash_ratio::Float64,
    capital::Float64,
    lookback_days::Int;
    horizon_days::Int = 3
)::EngineReport
    raw = download_data(tickers, lookback_days)
    data = clean_data(tickers, raw)
    models, residuals = fit_garch_models(data.returns)
    normal_corr = cor(residuals)

    backtest = run_kupiec_backtest(data.returns, equity_weights_within, models, normal_corr)
    regime = detect_market_regime(data.returns, equity_weights_within, models)
    stressed_corr = build_stressed_correlation(normal_corr, regime.corr_multiplier)

    opt_w = optimize_weights(models, stressed_corr, equity_weights_within)
    eff_w = opt_w .* (1.0 - regime.buffer_ratio)

    base_sim = simulate_risk(models, regime, stressed_corr, equity_weights_within .* (1.0 - baseline_cash_ratio), baseline_cash_ratio, capital; horizon_days=horizon_days)
    opt_sim = simulate_risk(models, regime, stressed_corr, eff_w, regime.buffer_ratio, capital; horizon_days=horizon_days)

    alloc = PortfolioAllocation(data.tickers, data.prices, zeros(Int, length(data.tickers)), eff_w .* capital, opt_w, eff_w, capital * regime.buffer_ratio, regime.buffer_ratio, zeros(length(data.tickers)))
    return EngineReport("PORTFOLIO OPTIMIZATION (V5.0 - MODE 2)", backtest, regime, opt_sim, alloc, base_sim, equity_weights_within, nothing)
end

"""
    select_autonomous_universe(data, models, corr, regime) -> Tuple

Rank the 50-stock BIST pool by composite risk-adjusted score, size N dynamically, and deduplicate correlated assets.
"""
function select_autonomous_universe(
    data::MarketData,
    models::Vector{GarchModel},
    corr_mat::Matrix{Float64}
)::Tuple{Vector{Int}, Vector{Float64}, Float64}
    n = length(data.tickers)
    scores = Float64[
        let ann_mu = models[i].mu * 252.0,
            ann_vol = sqrt(models[i].last_variance) * sqrt(252.0),
            avg_c = mean([corr_mat[i, j] for j in 1:n if j != i]),
            tail = abs(quantile(data.returns[:, i], 0.01))
            (ann_mu / max(ann_vol, 0.15)) - 0.45 * avg_c - 2.5 * tail
        end
        for i in 1:n
    ]

    ranked = sortperm(scores, rev=true)
    eq_w = fill(1.0 / n, n)
    broad_regime = detect_market_regime(data.returns, eq_w, models)
    avg_market_corr = (sum(corr_mat) - n) / (n * (n - 1))
    positive_candidates = count(x -> x > 0.05, scores)

    base_target = broad_regime.buffer_ratio >= 0.40 ? 13 : (broad_regime.buffer_ratio >= 0.20 ? 11 : 8)
    corr_adj = avg_market_corr > 0.45 ? 2 : (avg_market_corr < 0.30 ? -1 : 0)
    target_n = clamp(base_target + corr_adj, 6, min(15, max(6, positive_candidates)))

    selected = Int[]
    for idx in ranked
        length(selected) >= target_n && break
        if !any(s -> corr_mat[idx, s] > 0.72, selected)
            push!(selected, idx)
        end
    end
    for idx in ranked
        length(selected) >= target_n && break
        if !(idx in selected)
            push!(selected, idx)
        end
    end

    return selected, scores[selected], avg_market_corr
end

"""
    run_construction_mode(data, capital; ...) -> EngineReport

Execute Mode 3 (Autonomous Portfolio Construction): universe selection, bounded optimization, lot sizing, and risk simulation.
"""
function run_construction_mode(
    pool_tickers::Vector{String},
    capital::Float64,
    lookback_days::Int;
    horizon_days::Int = 3
)::EngineReport
    raw = download_data(pool_tickers, lookback_days)
    pool_data = clean_data(pool_tickers, raw)
    pool_models, pool_residuals = fit_garch_models(pool_data.returns)
    pool_corr = cor(pool_residuals)

    sel_idx, sel_scores, avg_corr = select_autonomous_universe(pool_data, pool_models, pool_corr)

    tickers = pool_data.tickers[sel_idx]
    prices = pool_data.prices[sel_idx]
    returns = pool_data.returns[:, sel_idx]
    models = pool_models[sel_idx]
    normal_corr = cor(pool_residuals[:, sel_idx])

    eq_w = fill(1.0 / length(tickers), length(tickers))
    regime = detect_market_regime(returns, eq_w, models)
    stressed_corr = build_stressed_correlation(normal_corr, regime.corr_multiplier)

    opt_w = optimize_weights(models, stressed_corr, eq_w)
    equity_budget = capital * (1.0 - regime.buffer_ratio)
    lots = floor.(Int, (equity_budget .* opt_w) ./ prices)
    values = lots .* prices
    cash_buffer = capital - sum(values)
    cash_ratio = cash_buffer / capital
    total_w = values ./ capital
    equity_w = total_w ./ sum(total_w)

    backtest = run_kupiec_backtest(returns, equity_w, models, normal_corr)
    sim = simulate_risk(models, regime, stressed_corr, total_w, cash_ratio, capital; horizon_days=horizon_days)
    alloc = PortfolioAllocation(tickers, prices, lots, values, equity_w, total_w, cash_buffer, cash_ratio, sel_scores)

    return EngineReport("AUTONOMOUS PORTFOLIO CONSTRUCTION (V5.0 - MODE 3)", backtest, regime, sim, alloc, nothing, nothing, avg_corr)
end

# =============================================================================
# 7. OUTPUT & PRESENTATION LAYER (SEPARATED FROM COMPUTATION)
# =============================================================================

function Base.show(io::IO, bt::BacktestResult)
    status = bt.passed ? "PASSED (Calibration Valid)" : "FAILED (Risk Miscalibrated)"
    println(io, "[KUPIEC POF BACKTEST — Last $(bt.test_days) Trading Days]")
    println(io, "    Expected Violations      : $(bt.expected_violations) days (1%)")
    println(io, "    Actual Violations        : $(bt.actual_violations) days")
    println(io, "    LR Statistic / P-Value   : $(bt.lr_stat) (p = $(bt.p_value))")
    println(io, "    Validation Status        : $(status)")
end

function Base.show(io::IO, reg::RegimeState)
    println(io, "[AUTONOMOUS REGIME DETECTOR]")
    println(io, "    Switch Status            : $(reg.switch_status)")
    println(io, "    Active Regime            : $(reg.label)")
    println(io, "    Decision Metrics         : 3d Vol: $(round(reg.vol_ratio_3d, digits=2))x | 10d Vol: $(round(reg.vol_ratio_10d, digits=2))x | GARCH Heat: $(round(reg.garch_heat, digits=2))x | 5d Ret: $(round(reg.return_5d * 100, digits=2))%")
end

"""
    print_quantiles_and_histogram(io::IO, sim::SimulationResult)

Write quantile summary and ASCII histogram of simulation outcomes to `io`.
"""
function print_quantiles_and_histogram(io::IO, sim::SimulationResult)
    println(io, "-----------------------------------------------------------------")
    println(io, "[SCENARIO QUANTILE MAP — $(length(sim.net_pnl)) Scenarios]")
    qs = [0.01, 0.05, 0.10, 0.25, 0.50, 0.75, 0.90, 0.95, 0.99]
    labels = ["1%  (VaR Tail)   ", "5%  (Severe)     ", "10% (Pessimistic)", "25% (Lower Quart)", "50% (MEDIAN)     ", "75% (Upper Quart)", "90% (Optimistic) ", "95% (Rally)      ", "99% (Upper Tail) "]
    for (q, lbl) in zip(qs, labels)
        val = quantile(sim.net_pnl, q)
        pct = (val / sim.capital) * 100.0
        sgn = val >= 0 ? "+" : ""
        println(io, "    $(lbl) : $(lpad(sgn * string(round(val, digits=2)), 11)) TL  ($(sgn)$(round(pct, digits=2))%)")
    end

    println(io, "-----------------------------------------------------------------")
    println(io, "[PNL DISTRIBUTION HISTOGRAM]")
    bounds = [-Inf, -150_000.0, -100_000.0, -50_000.0, 0.0, 50_000.0, 100_000.0, 150_000.0, Inf]
    names = ["< -150,000 TL       ", "-150,000 .. -100,000", "-100,000 ..  -50,000", " -50,000 ..        0", "       0 ..  +50,000", " +50,000 .. +100,000", "+100,000 .. +150,000", "> +150,000 TL       "]
    total = length(sim.net_pnl)
    for i in eachindex(names)
        cnt = count(x -> bounds[i] < x <= bounds[i + 1], sim.net_pnl)
        pct = (cnt / total) * 100.0
        bar = repeat("█", round(Int, pct * 0.7))
        println(io, "    $(names[i]) | $(lpad(cnt, 6)) ($(lpad(round(pct, digits=2), 5))%) | $(bar)")
    end
end

"""
    print_report(io::IO, report::EngineReport)

Write formatted `EngineReport` summary to `io`.
"""
function print_report(io::IO, report::EngineReport)
    sim = report.simulation
    println(io, "\n=================================================================")
    println(io, "   $(report.mode_title)")
    println(io, "=================================================================")

    if !isnothing(report.allocation) && isnothing(report.previous_weights)
        alloc = report.allocation
        println(io, "[PORTFOLIO ALLOCATION — $(length(alloc.tickers)) Stocks | Avg Corr: $(round(report.avg_market_corr, digits=2))]")
        println(io, "    Ticker   | Price (TL) | Lots       | Value (TL)    | Weight   | Score")
        for i in eachindex(alloc.tickers)
            t = rpad(replace(alloc.tickers[i], ".IS" => ""), 8)
            p = lpad(round(alloc.prices[i], digits=2), 10)
            l = lpad(alloc.lots[i], 10)
            v = lpad(round(alloc.values[i], digits=2), 13)
            w = lpad("$(round(alloc.total_weights[i] * 100, digits=2))%", 8)
            s = lpad(round(alloc.scores[i], digits=3), 6)
            println(io, "    $(t) | $(p) | $(l) | $(v) | $(w) | $(s)")
        end
        println(io, "    Cash / PPF Buffer: $(round(alloc.cash_buffer, digits=2)) TL ($(round(alloc.cash_ratio * 100, digits=2))%)")
        println(io, "-----------------------------------------------------------------")
    end

    show(io, report.backtest)
    println(io, "-----------------------------------------------------------------")
    show(io, report.regime)
    println(io, "-----------------------------------------------------------------")

    if !isnothing(report.previous_weights) && !isnothing(report.allocation)
        alloc = report.allocation
        println(io, "[REBALANCING WEIGHTS]")
        for i in eachindex(alloc.tickers)
            t = rpad(replace(alloc.tickers[i], ".IS" => ""), 8)
            old_w = lpad("$(round(report.previous_weights[i] * 100, digits=1))%", 6)
            new_w = lpad("$(round(alloc.total_weights[i] * 100, digits=1))%", 6)
            println(io, "    $(t) | Old: $(old_w) -> New (incl. buffer): $(new_w)")
        end
        println(io, "    CASH/PPF | New Buffer: $(round(alloc.cash_ratio * 100, digits=1))%")
        println(io, "-----------------------------------------------------------------")
    end

    println(io, "[MONTE CARLO RISK METRICS — $(sim.horizon_days)-Day Horizon / 99% Confidence]")
    println(io, "    $(sim.horizon_days)-Day 99% VaR           : $(round(sim.var_amount, digits=2)) TL ($(round(sim.var_ratio, digits=2))%)")
    println(io, "    $(sim.horizon_days)-Day 99% CVaR          : $(round(sim.cvar_amount, digits=2)) TL ($(round(sim.cvar_ratio, digits=2))%)")
    println(io, "    Worst Scenario Loss      : $(round(sim.worst_loss, digits=2)) TL")
    println(io, "    Best Scenario Gain       : +$(round(sim.best_gain, digits=2)) TL")
    println(io, "    Expected Net PnL         : $(round(sim.expected_pnl, digits=2)) TL")
    println(io, "    Probability of Profit    : $(round(sim.win_probability, digits=2))%")

    print_quantiles_and_histogram(io, sim)

    println(io, "-----------------------------------------------------------------")
    println(io, "[CONDITIONAL EXPECTATIONS & CORE DENSITY]")
    println(io, "    Expected Gain (|PnL>0)   : +$(round(sim.conditional.expected_gain, digits=2)) TL")
    println(io, "    Expected Loss (|PnL<0)   : $(round(sim.conditional.expected_loss, digits=2)) TL")
    println(io, "    Payoff Ratio             : $(round(sim.conditional.payoff_ratio, digits=2))x")
    println(io, "    Central 50% Band         : $(round(sim.conditional.q25, digits=2)) TL <--> +$(round(sim.conditional.q75, digits=2)) TL")
    println(io, "    Core Mean                : $(round(sim.conditional.core_mean, digits=2)) TL")
    println(io, "=================================================================")
end

"""
    save_scenarios_csv(sim::SimulationResult, filename::String)::String

Persist simulated scenario paths to `filename` and return the output path.
"""
function save_scenarios_csv(sim::SimulationResult, filename::String)::String
    path = joinpath(homedir(), "Desktop", filename)
    mkpath(dirname(path))
    n = length(sim.net_pnl)
    open(path, "w") do io
        println(io, "Scenario_Id,Net_PnL_TL,Return_Pct,Terminal_Value_TL")
        data = hcat(1:n, round.(sim.net_pnl, digits=2), round.((sim.net_pnl ./ sim.capital) .* 100.0, digits=4), round.(sim.terminal_values, digits=2))
        writedlm(io, data, ',')
    end
    return path
end

# =============================================================================
# 8. CLI PROMPT & ENTRY POINT
# =============================================================================

"""
    prompt_mode_choice()::String

Prompt interactively until a valid mode choice in `1:3` is entered.
"""
function prompt_mode_choice()::String
    while true
        println("\n=== BIST 100 QUANTITATIVE PORTFOLIO & RISK ENGINE (V5.0) ===")
        println("  [1] Portfolio Risk Analysis")
        println("  [2] Portfolio Optimization")
        println("  [3] Autonomous Portfolio Construction (50-Stock Pool)")
        print("\nSelect mode (1, 2, or 3): ")
        flush(stdout)
        choice = strip(readline())

        if choice in ("1", "2", "3")
            return choice
        end
        println("\n[!] Invalid selection ('$choice'). Please enter 1, 2, or 3.")
    end
end


