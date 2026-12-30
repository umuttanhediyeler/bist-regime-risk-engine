using Documenter
using BistRegimeRiskEngine

makedocs(
    sitename = "BistRegimeRiskEngine.jl",
    modules = [BistRegimeRiskEngine],
    format = Documenter.HTMLl(;
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://umuttanhediyeler.github.io/bist-regime-risk-engine/",
    ),
    pages = [
        "Home" => "index.md",
        "API Reference" => "api.md",
    ],
)

deploydocs(
    repo = "github.com/umuttanhediyeler/bist-regime-risk-engine.git",
    devbranch = "main",
)
