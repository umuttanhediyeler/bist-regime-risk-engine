# Legal Notice & Disclaimer / Yasal Uyarı ve Sorumluluk Reddi

## 1. Academic & Educational Purpose Only
This repository (**BIST Regime Risk Engine**) and all accompanying source code, mathematical models, simulations, parameters, and outputs are developed **strictly for academic research, econometric modeling, and educational purposes**.

## 2. Not Investment Advice (International)
Nothing contained in this software or its generated outputs constitutes:
- Financial, investment, legal, or tax advice;
- A recommendation, solicitation, or offer to buy, sell, or hold any security, equity, fund, or financial instrument;
- A portfolio management or investment advisory service.

All investment decisions carry a substantial risk of financial loss. Users are solely responsible for conducting their own independent due diligence and consulting licensed financial professionals before making any real-world investment decisions.

## 3. Model Limitations & Market Assumptions
The engine implements statistical approximations (No-Intercept GARCH(1,1), Student-$t$ innovations, Poisson jump-diffusion, and Cholesky-decomposed stressed correlations). These models are subject to inherent limitations:
- **No Guarantee of Future Performance:** Historical returns, volatility estimates, and Kupiec POF backtest results do not guarantee future market behavior or risk bounds.
- **Extreme Events (Black Swans):** Unprecedented macroeconomic shocks, regulatory interventions, trading halts, or liquidity freezes may exceed simulated VaR/CVaR estimates and the ±10% daily price-limit assumption.
- **Data Accuracy:** Market data is fetched from third-party public endpoints (Yahoo Finance). The maintainer makes no warranty regarding the completeness, timeliness, or accuracy of external data feeds, which may be delayed, adjusted, or interrupted.
- **Static Cost & Rate Assumptions:** Transaction costs (`0.25%`) and Money Market Fund (PPF) annual yield assumptions (`45%`) are illustrative baseline parameters and do not reflect real-time brokerage commissions, slippage, or changing interest rates.

## 4. Limitation of Liability
Provided under the **MIT License** on an **"AS IS"** basis without warranty of any kind, express or implied. Under no circumstances shall the author (**Umut Güney**), contributors, or affiliated academic institutions be held liable for any direct, indirect, incidental, consequential, or financial losses arising from the use of, or inability to use, this software or its outputs.

---

## Türkçe Yasal Uyarı (SPK Mevzuatı Kapsamında)

Bu depoda (**BIST Regime Risk Engine**) yer alan tüm kaynak kodları, ekonometrik modeller, Monte Carlo simülasyonları, optimizasyon algoritmaları ve üretilen rapor çıktıları **yalnızca akademik araştırma, eğitim ve yazılım geliştirme amaçlıdır**.

* **Yatırım Danışmanlığı Değildir:** Bu çalışmada yer alan hiçbir bilgi, skor, ağırlık dağılımı veya portföy önerisi **Sermaye Piyasası Kurulu (SPK)** mevzuatı kapsamında *yatırım danışmanlığı* veya *al-sat tavsiyesi* niteliği taşımaz.
* **Veri ve Model Sınırlılıkları:** Finansal piyasalar yüksek belirsizlik ve tahmin edilemeyen şoklar içerir. Geçmiş fiyat verilerine dayalı GARCH(1,1) tahminleri, Kupiec POF backtest sonuçları ve 250.000 senaryoluk simülasyon çıktıları gelecekteki getirileri veya maksimum kayıpları garanti etmez. Üçüncü taraf kaynaklardan (Yahoo Finance) çekilen verilerdeki gecikme, bölünme veya hatalardan proje sahibi sorumlu tutulamaz.
* **Sorumluluk Reddi:** Yazılım, MIT Lisansı kapsamında **"OLDUĞU GİBİ"** sunulmaktadır. Bu kodun veya çıktılarının gerçek piyasa işlemlerinde kullanılması sonucu doğabilecek her türlü doğrudan veya dolaylı maddi/manevi zarardan yalnızca kullanıcı sorumludur. Proje sahibi (**Umut Güney**) ve katkıda bulunanlar hiçbir koşulda sorumlu tutulamaz.
