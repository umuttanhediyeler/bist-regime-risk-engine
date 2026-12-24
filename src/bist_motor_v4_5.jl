using Downloads, JSON3, ARCHModels, Distributions, LinearAlgebra, Statistics, Dates, Random, DelimitedFiles

# 1. VERİ ÇEKME VE TEMİZLEME (50 HİSSELİK GENİŞ HAVUZ DESTEKLİ)
function veri_cek_ve_temizle(hisseler::Vector{String}, lookback_gun::Int)
    bitis_unix = round(Int, datetime2unix(now()))
    baslangic_unix = round(Int, datetime2unix(now() - Day(round(Int, lookback_gun * 1.6))))
    
    ham_veriler = Dict{String, Vector{Float64}}()
    son_fiyatlar = Dict{String, Float64}()
    gecerli_hisseler = String[]
    headers = ["User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)"]
    
    for sembol in hisseler
        try
            url = "https://query1.finance.yahoo.com/v8/finance/chart/$(sembol)?period1=$(baslangic_unix)&period2=$(bitis_unix)&interval=1d"
            io = IOBuffer()
            Downloads.download(url, io; headers=headers)
            json_veri = JSON3.read(String(take!(io)))
            
            ham_kapanislar = json_veri.chart.result[1].indicators.quote[1].close
            temiz_fiyatlar = Float64[Float64(x) for x in ham_kapanislar if !isnothing(x)]
            if length(temiz_fiyatlar) >= 260
                ham_veriler[sembol] = temiz_fiyatlar[max(1, end - lookback_gun):end]
                son_fiyatlar[sembol] = temiz_fiyatlar[end]
                push!(gecerli_hisseler, sembol)
            end
        catch
            # Veri dönmeyen veya bölünme/sembol değişikliği yaşayan tahtayı sessizce atla
        end
        sleep(0.06)
    end
    
    min_uzunluk = minimum(length(v) for v in values(ham_veriler))
    fiyat_matrisi = hcat([ham_veriler[s][end-min_uzunluk+1:end] for s in gecerli_hisseler]...)
    guncel_fiyat_vektoru = [son_fiyatlar[s] for s in gecerli_hisseler]
    return diff(log.(fiyat_matrisi), dims=1), gecerli_hisseler, guncel_fiyat_vektoru
end

# 2. NO-INTERCEPT GARCH(1,1) KALİBRASYONU
function garch_kalibre_et(getiriler::Matrix{Float64})
    n_varlik = size(getiriler, 2)
    parametreler = Vector{NamedTuple{(:mu, :omega, :alpha, :beta, :son_varyans, :kosullu_vol_serisi), Tuple{Float64, Float64, Float64, Float64, Float64, Vector{Float64}}}}(undef, n_varlik)
    standart_artiklar = similar(getiriler)
    
    for i in 1:n_varlik
        seri_yuzde = getiriler[:, i] .* 100.0
        model = fit(GARCH{1, 1}, seri_yuzde; meanspec=NoIntercept)
        koef = coef(model)
        
        omega_dec = clamp(koef[1] / 10000.0, 1e-7, 1e-4)
        alpha = clamp(koef[2], 0.02, 0.15)
        beta = clamp(koef[3], 0.60, 0.96 - alpha)
        tarihsel_mu = clamp(mean(getiriler[:, i]), -0.001, 0.0008)
        
        kosullu_vol_dec = volatilities(model) ./ 100.0
        son_var = clamp(kosullu_vol_dec[end]^2, 1e-6, 0.0025)
        
        parametreler[i] = (
            mu = tarihsel_mu, 
            omega = omega_dec, 
            alpha = alpha, 
            beta = beta, 
            son_varyans = son_var,
            kosullu_vol_serisi = kosullu_vol_dec
        )
        standart_artiklar[:, i] = (getiriler[:, i] .- tarihsel_mu) ./ kosullu_vol_dec
    end
    
    return parametreler, standart_artiklar
end

# POZİTİF TANIMLI KORELASYON DÜZELTİCİ
function en_yakin_korelasyon_matrisi(M::Matrix{Float64})
    F = eigen(Symmetric(M))
    duzeltilmis_ozdegerler = max.(F.values, 1e-5)
    B = F.vectors * Diagonal(duzeltilmis_ozdegerler) * F.vectors'
    d = 1.0 ./ sqrt.(diag(B))
    return Symmetric((d .* B) .* d')
end

# 3. KUPIEC POF BACKTESTING MODÜLÜ
function kupiec_backtest(
    getiriler::Matrix{Float64}, 
    agirliklar::Vector{Float64}, 
    garch_params, 
    normal_kor::Matrix{Float64}; 
    test_gun_sayisi::Int = 250, 
    guven_duzeyi::Float64 = 0.99
)
    toplam_gun = size(getiriler, 1)
    T = min(test_gun_sayisi, toplam_gun - 10)
    baslangic_idx = toplam_gun - T + 1
    
    ihlal_sayisi = 0
    z_kritik = quantile(Normal(0, 1), 1.0 - guven_duzeyi)
    
    for t in baslangic_idx:toplam_gun
        gercek_portfoy_getirisi = dot(agirliklar, getiriler[t, :])
        vol_vektoru = [garch_params[i].kosullu_vol_serisi[t-1] for i in 1:length(agirliklar)]
        
        D = Diagonal(vol_vektoru)
        kovaryans_t = D * normal_kor * D
        portfoy_vol_t = sqrt(agirliklar' * kovaryans_t * agirliklar)
        
        gunluk_var_esigi = z_kritik * portfoy_vol_t * 1.15
        
        if gercek_portfoy_getirisi < gunluk_var_esigi
            ihlal_sayisi += 1
        end
    end
    
    p = 1.0 - guven_duzeyi
    p_hat = ihlal_sayisi / T
    
    if ihlal_sayisi == 0
        lr_pof = -2.0 * (T * log(1.0 - p))
    elseif ihlal_sayisi == T
        lr_pof = -2.0 * (T * log(p))
    else
        log_beklenen = (T - ihlal_sayisi) * log(1.0 - p) + ihlal_sayisi * log(p)
        log_gerceklesen = (T - ihlal_sayisi) * log(1.0 - p_hat) + ihlal_sayisi * log(p_hat)
        lr_pof = -2.0 * (log_beklenen - log_gerceklesen)
    end
    
    p_degeri = 1.0 - cdf(Chisq(1), lr_pof)
    durum = lr_pof < 3.841 ? "GEÇTİ (Model Kalibrasyonu Doğru)" : "KALDI (Model Riski Yanlış Ölçüyor!)"
    
    return (
        Test_Gunu = T,
        Beklenen_Ihlal = round(T * p, digits=1),
        Gerceklesen_Ihlal = ihlal_sayisi,
        LR_Istatistigi = round(lr_pof, digits=3),
        P_Degeri = round(p_degeri, digits=3),
        Durum = durum
    )
end

# 4. OTONOM PİYASA & MAKRO REJİM DEDEKTÖRÜ
function otonom_rejim_belirle(getiriler::Matrix{Float64}, agirliklar::Vector{Float64}, garch_params)
    portfoy_serisi = getiriler * agirliklar
    
    vol_3g = std(portfoy_serisi[end-2:end])
    vol_250g = std(portfoy_serisi[end-250:end])
    oran_3g = vol_3g / vol_250g
    
    vol_10g = std(portfoy_serisi[end-9:end])
    oran_10g = vol_10g / vol_250g
    
    garch_oranlar = [sqrt(p.son_varyans) / median(p.kosullu_vol_serisi) for p in garch_params]
    ort_garch_atesi = dot(agirliklar, garch_oranlar)
    
    son_5g_getiri = sum(portfoy_serisi[end-4:end])
    
    if oran_3g > 1.50 || son_5g_getiri < -0.065 || (oran_10g > 1.35 && ort_garch_atesi > 1.25)
        return (
            vol_carpani = 1.35,
            sicrama_olas = 0.045,
            kor_carpani = 1.25,
            tampon_orani = 0.40,
            anahtar_durumu = "AÇIK (YÜKSEK ALARM)",
            etiket = "YÜKSEK ALARM — Otonom Piyasa Şoku / Sert Satış Baskısı Tespit Edildi",
            metrik_ozeti = "3g Vol: $(round(oran_3g, digits=2))x | 10g Vol: $(round(oran_10g, digits=2))x | GARCH Ateşi: $(round(ort_garch_atesi, digits=2))x | 5g Getiri: %$(round(son_5g_getiri*100, digits=2))"
        )
    elseif oran_3g > 1.20 || oran_10g > 1.15 || ort_garch_atesi > 1.15 || son_5g_getiri < -0.035
        return (
            vol_carpani = 1.18,
            sicrama_olas = 0.025,
            kor_carpani = 1.20,
            tampon_orani = 0.20,
            anahtar_durumu = "YARI AÇIK (ORTA ALARM)",
            etiket = "ORTA ALARM — Artan Oynaklık / Veri & Bilanço Sıkışması Tespit Edildi",
            metrik_ozeti = "3g Vol: $(round(oran_3g, digits=2))x | 10g Vol: $(round(oran_10g, digits=2))x | GARCH Ateşi: $(round(ort_garch_atesi, digits=2))x | 5g Getiri: %$(round(son_5g_getiri*100, digits=2))"
        )
    else
        return (
            vol_carpani = 1.0,
            sicrama_olas = 0.015,
            kor_carpani = 1.15,
            tampon_orani = 0.00,
            anahtar_durumu = "KAPALI (NORMAL REJİM)",
            etiket = "NORMAL REJİM — Piyasa Oynaklığı Dengeli & Sakin",
            metrik_ozeti = "3g Vol: $(round(oran_3g, digits=2))x | 10g Vol: $(round(oran_10g, digits=2))x | GARCH Ateşi: $(round(ort_garch_atesi, digits=2))x | 5g Getiri: %$(round(son_5g_getiri*100, digits=2))"
        )
    end
end

# 5. DİNAMİK ÇEŞİTLENDİRME & KISITLI MİN-CVaR AĞIRLIK OPTİMİZASYONU
function agirlik_optimize_et(
    garch_params,
    stres_kor::Symmetric{Float64, Matrix{Float64}},
    baslangic_w::Vector{Float64};
    iterasyon::Int = 45_000
)
    n = length(baslangic_w)
    # Hisse sayısına göre dinamik alt/üst sınırlar (toplam %100'ü her zaman sağlamalı)
    min_hisse_payi = min(0.03, 0.60 / n)
    max_hisse_payi = max(0.18, min(0.28, 1.80 / n))
    
    vol_vektoru = [sqrt(p.son_varyans) for p in garch_params]
    mu_vektoru = [p.mu for p in garch_params]
    
    D = Diagonal(vol_vektoru)
    kovaryans = D * stres_kor * D
    
    inv_cov = pinv(Matrix(kovaryans))
    w_minvar = max.(inv_cov * ones(n), 0.0)
    w_minvar ./= sum(w_minvar)
    
    en_iyi_w = copy(baslangic_w)
    
    function skor_hesapla(w::Vector{Float64})
        p_vol = sqrt(w' * kovaryans * w)
        p_mu = dot(w, mu_vektoru)
        yogunlasma_cezasi = 0.15 * sum(w .^ 2)
        return (p_mu * 252.0) - 2.4 * (p_vol * sqrt(252.0)) - yogunlasma_cezasi
    end
    
    en_iyi_skor = skor_hesapla(en_iyi_w)
    
    for k in 1:iterasyon
        aday = k == 1 ? copy(w_minvar) : begin
            g = rand(Gamma(1.5, 1.0), n)
            g ./ sum(g)
        end
        
        for _ in 1:15
            aday = clamp.(aday, min_hisse_payi, max_hisse_payi)
            fark = 1.0 - sum(aday)
            abs(fark) < 1e-9 && break
            if fark > 0
                uygun = findall(x -> x < max_hisse_payi - 1e-9, aday)
                isempty(uygun) && break
                aday[uygun] .+= fark / length(uygun)
            else
                uygun = findall(x -> x > min_hisse_payi + 1e-9, aday)
                isempty(uygun) && break
                aday[uygun] .+= fark / length(uygun)
            end
        end
        aday ./= sum(aday)
        
        s = skor_hesapla(aday)
        if s > en_iyi_skor
            en_iyi_skor = s
            en_iyi_w = aday
        end
    end
    
    return en_iyi_w
end

# 6. KOŞULLU YÖN BEKLENTİSİ & MERKEZ YOĞUNLUK ÇEKİRDEĞİ (V4.3)
function yogunluk_ve_kosullu_analiz(net_pnl::Vector{Float64})
    kar_senaryolari = filter(x -> x > 0.0, net_pnl)
    zarar_senaryolari = filter(x -> x < 0.0, net_pnl)
    
    kosullu_ort_kar = isempty(kar_senaryolari) ? 0.0 : mean(kar_senaryolari)
    kosullu_ort_zarar = isempty(zarar_senaryolari) ? 0.0 : mean(zarar_senaryolari)
    payoff_orani = kosullu_ort_zarar < 0.0 ? kosullu_ort_kar / abs(kosullu_ort_zarar) : Inf
    
    q25 = quantile(net_pnl, 0.25)
    q75 = quantile(net_pnl, 0.75)
    cekirdek_senaryolar = filter(x -> (x >= q25 && x <= q75), net_pnl)
    cekirdek_ort = mean(cekirdek_senaryolar)
    
    return (
        Kosullu_Kar = kosullu_ort_kar,
        Kosullu_Zarar = kosullu_ort_zarar,
        Payoff_Orani = payoff_orani,
        Q25 = q25,
        Q75 = q75,
        Cekirdek_Ort = cekirdek_ort
    )
end

# 7. ÇEKİRDEK V4.3 MONTE CARLO RİSK SİMÜLASYONU
function v4_3_risk_simulasyonu(
    getiriler::Matrix{Float64},
    garch_params,
    normal_kor::Matrix{Float64},
    rejim,
    gecerli_stres_kor::Symmetric{Float64, Matrix{Float64}},
    hisse_agirliklari::Vector{Float64},
    tampon_orani::Float64,
    sermaye::Float64;
    holding_period::Int = 3,
    senaryo_sayisi::Int = 250_000,
    guven_duzeyi::Float64 = 0.99,
    ppf_yillik_faiz::Float64 = 0.45
)
    n_varlik = length(hisse_agirliklari)
    L_kor = cholesky(gecerli_stres_kor).L
    
    serbestlik_derecesi = 6.0
    chi_dagilimi = Chisq(serbestlik_derecesi)
    poisson_sicrama = Poisson(rejim.sicrama_olas)
    normal_sicrama = Normal(-0.025, 0.015)
    
    taban_log = log(0.90)
    tavan_log = log(1.10)
    islem_maliyeti_orani = 0.0025
    ppf_donem_carpani = (1.0 + ppf_yillik_faiz)^(holding_period / 252.0)
    
    net_son_degerler = zeros(Float64, senaryo_sayisi)
    
    Threads.@threads for s in 1:senaryo_sayisi
        guncel_varyans = [p.son_varyans * (rejim.vol_carpani^2) for p in garch_params]
        kumulatif_getiri = zeros(Float64, n_varlik)
        
        for gun in 1:holding_period
            Z = randn(n_varlik)
            korelasyonlu_Z = L_kor * Z
            ki_kare = rand(chi_dagilimi)
            t_soku = korelasyonlu_Z .* sqrt((serbestlik_derecesi - 2.0) / ki_kare)
            
            sicrama_sayisi = rand(poisson_sicrama)
            piyasa_sicramasi = sicrama_sayisi > 0 ? sum(rand(normal_sicrama, sicrama_sayisi)) : 0.0
            
            for i in 1:n_varlik
                p = garch_params[i]
                gunluk_vol = sqrt(guncel_varyans[i])
                epsilon_t = gunluk_vol * t_soku[i]
                
                ham_r_t = (p.mu - 0.5 * guncel_varyans[i]) + epsilon_t + piyasa_sicramasi
                r_t = clamp(ham_r_t, taban_log, tavan_log)
                kumulatif_getiri[i] += r_t
                
                yeni_var = p.omega + p.alpha * (epsilon_t^2) + p.beta * guncel_varyans[i]
                guncel_varyans[i] = clamp(yeni_var, 1e-6, 0.0064)
            end
        end
        
        hisse_carpanlari = exp.(kumulatif_getiri)
        hisse_brut = sermaye * dot(hisse_agirliklari, hisse_carpanlari)
        hisse_net = hisse_brut * (1.0 - islem_maliyeti_orani)
        tampon_net = (sermaye * tampon_orani) * ppf_donem_carpani
        net_son_degerler[s] = hisse_net + tampon_net
    end
    
    net_pnl = net_son_degerler .- sermaye
    alfa = 1.0 - guven_duzeyi
    var_tutar = -quantile(net_pnl, alfa)
    cvar_tutar = -mean(filter(x -> x <= -var_tutar, net_pnl))
    
    return (
        Net_PnL = net_pnl,
        Net_Son_Degerler = net_son_degerler,
        VaR = var_tutar,
        VaR_Oran = (var_tutar / sermaye) * 100.0,
        CVaR = cvar_tutar,
        CVaR_Oran = (cvar_tutar / sermaye) * 100.0,
        En_Kotu = -minimum(net_pnl),
        En_Iyi = maximum(net_pnl),
        Net_Beklenti = mean(net_pnl),
        Kazanma_Olas = count(x -> x > 0.0, net_pnl) / senaryo_sayisi * 100.0,
        Yogunluk = yogunluk_ve_kosullu_analiz(net_pnl)
    )
end

# YARDIMCI GÖRSELLEŞTİRME: YÜZDELİK DİLİMLER & HİSTOGRAM
function senaryo_dagilimini_yazdir(net_pnl::Vector{Float64}, sermaye::Float64, baslangic_no::Int)
    println("-----------------------------------------------------------------")
    println("[$(baslangic_no)] 250.000 SENARYO YÜZDELİK DİLİM HARİTASI (Kötüden İyiye Sıralı Kâr/Zarar Eşikleri)")
    dilimler = [0.01, 0.05, 0.10, 0.25, 0.50, 0.75, 0.90, 0.95, 0.99]
    etiketler = [
        "%1  (VaR Kuyruk Sınırı) ",
        "%5  (Ağır Kötümser)      ",
        "%10 (Kötümser)           ",
        "%25 (Alt Çeyrek)         ",
        "%50 (MEDYAN - Tam Orta)  ",
        "%75 (Üst Çeyrek)         ",
        "%90 (İyimser)            ",
        "%95 (Güçlü Ralli)        ",
        "%99 (Tepe Kâr Sınırı)    "
    ]
    for (q, etiket) in zip(dilimler, etiketler)
        val = quantile(net_pnl, q)
        pct = (val / sermaye) * 100.0
        isaret = val >= 0 ? "+" : ""
        println("    $etiket : $(lpad(isaret * string(round(val, digits=2)), 11)) TL  ($(isaret)$(round(pct, digits=2))%)")
    end
    
    println("-----------------------------------------------------------------")
    println("[$(baslangic_no + 1)] 250.000 SENARYO DAĞILIM HİSTOGRAMI (KÂR / ZARAR YOĞUNLUĞU)")
    sinirlar = [-Inf, -150_000.0, -100_000.0, -50_000.0, 0.0, 50_000.0, 100_000.0, 150_000.0, Inf]
    aralik_adlari = [
        "< -150.000 TL         ",
        "-150.000 .. -100.000  ",
        "-100.000 ..  -50.000  ",
        " -50.000 ..        0  ",
        "       0 ..  +50.000  ",
        " +50.000 .. +100.000  ",
        "+100.000 .. +150.000  ",
        "> +150.000 TL         "
    ]
    toplam = length(net_pnl)
    for i in 1:length(aralik_adlari)
        alt, ust = sinirlar[i], sinirlar[i+1]
        adet = count(x -> (x > alt && x <= ust), net_pnl)
        oran = (adet / toplam) * 100.0
        cubuk_uzunlugu = round(Int, oran * 0.7)
        cubuk = repeat("█", cubuk_uzunlugu)
        println("    $(aralik_adlari[i]) | $(lpad(adet, 6)) (%$(lpad(round(oran, digits=2), 5))) | $cubuk")
    end
end

# İNTERAKTİF CSV DIŞA AKTARIM SORUSU (y / n)
function interaktif_csv_kaydet(net_pnl::Vector{Float64}, net_son_degerler::Vector{Float64}, sermaye::Float64, dosya_adi::String)
    print("\n250.000 senaryo CSV dosyası olarak Masaüstüne kaydedilsin mi? (y/n): ")
    flush(stdout)
    cevap = lowercase(strip(readline()))
    
    if cevap == "y" || cevap == "yes" || cevap == "evet"
        tam_csv_yolu = joinpath(homedir(), "Desktop", dosya_adi)
        mkpath(dirname(tam_csv_yolu))
        n = length(net_pnl)
        open(tam_csv_yolu, "w") do io
            println(io, "Senaryo_No,Net_PnL_TL,Getiri_Yuzde,Son_Portfoy_Degeri_TL")
            veri_matrisi = hcat(
                1:n,
                round.(net_pnl, digits=2),
                round.((net_pnl ./ sermaye) .* 100.0, digits=4),
                round.(net_son_degerler, digits=2)
            )
            writedlm(io, veri_matrisi, ',')
        end
        boyut_mb = round(filesize(tam_csv_yolu) / (1024 * 1024), digits=2)
        println("✓ CSV başarıyla kaydedildi: $(tam_csv_yolu) ($(boyut_mb) MB)")
    else
        println("✗ CSV kaydı atlandı.")
    end
end

# --- 50 HİSSELİK GENİŞ BIST LİKİT HAVUZU & MEVCUT PORTFÖY ---
bist_likit_havuz_50 = [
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

mevcut_sepet = [
    "ASELS.IS", "BIMAS.IS", "TUPRS.IS", "GARAN.IS", "KCHOL.IS",
    "THYAO.IS", "ENKAI.IS", "ENJSA.IS", "TCELL.IS", "FROTO.IS"
]
# 10 hisselik hisse içi ağırlık dağılımı (Hisse Tutarı: 847.910,30 TL | Nakit PPF Tamponu: 152.089,70 TL)
mevcut_agirliklar = [
    0.07683, 0.14062, 0.11209, 0.05391, 0.08808,
    0.07764, 0.14709, 0.12715, 0.08293, 0.09366
]
sermaye = 1_000_000.0
lookback_window = 756

println("\n=================================================================")
println("   KURUMSAL BIST 100 KANTİTATİF PORTFÖY & RİSK SİSTEMİ (V4.5)    ")
println("=================================================================")
println("  [1] Portföy Risk Analizi")
println("      (Mevcut 10 hisselik portföyünün V4.3 risk analizini yapar)")
println("  [2] Portföy Optimizasyonu")
println("      (Mevcut 10 hissede ağırlık rebalansı + nakit tamponu kurar ve V4.3 çalıştırır)")
println("  [3] Optimum Portföy Oluşturma (Tam Rejim Korumalı + 50 Hisse Havuzu)")
println("      (1.000.000 TL bütçeyle piyasa durumuna göre dinamik sayıda hisse seçer,")
println("       rejim tamponu + lot/dağılım reçetesi kurar ve V4.3 risk analizi çalıştırır)")
print("\nNe yapmak istersiniz? (1, 2 veya 3): ")
flush(stdout)
secim = strip(readline())

if secim == "2"
    println("\n>>> [2] PORTFÖY OPTİMİZASYONU BAŞLATILIYOR (Mevcut Sepet Korunuyor)...")
    getiriler, hisseler, _ = veri_cek_ve_temizle(mevcut_sepet, lookback_window)
    garch_params, artiklar = garch_kalibre_et(getiriler)
    normal_kor = cor(artiklar)
    
    backtest = kupiec_backtest(getiriler, mevcut_agirliklar, garch_params, normal_kor)
    rejim = otonom_rejim_belirle(getiriler, mevcut_agirliklar, garch_params)
    
    ham_stres_kor = clamp.(normal_kor .* rejim.kor_carpani, -0.98, 0.98)
    ham_stres_kor[diagind(ham_stres_kor)] .= 1.0
    gecerli_stres_kor = en_yakin_korelasyon_matrisi(ham_stres_kor)
    
    opt_hisse_ici_w = agirlik_optimize_et(garch_params, gecerli_stres_kor, mevcut_agirliklar)
    tampon_orani = rejim.tampon_orani
    efektif_w = opt_hisse_ici_w .* (1.0 - tampon_orani)
    
    ham_sim = v4_3_risk_simulasyonu(getiriler, garch_params, normal_kor, rejim, gecerli_stres_kor, mevcut_agirliklar .* 0.84791, 0.15209, sermaye)
    sim = v4_3_risk_simulasyonu(getiriler, garch_params, normal_kor, rejim, gecerli_stres_kor, efektif_w, tampon_orani, sermaye)
    
    println("\n=================================================================")
    println("   PORTFÖY OPTİMİZASYONU & RİSK ANALİZ RAPORU (V4.5 - MOD 2)     ")
    println("=================================================================")
    println("[1] KUPIEC POF BACKTEST (Son $(backtest.Test_Gunu) İşlem Günü Denetimi)")
    println("    Beklenen İhlal Sayısı    : $(backtest.Beklenen_Ihlal) gün (%1)")
    println("    Gerçekleşen İhlal Sayısı : $(backtest.Gerceklesen_Ihlal) gün")
    println("    LR İstatistiği / P-Değeri: $(backtest.LR_Istatistigi) (p = $(backtest.P_Degeri))")
    println("    Model Güvenilirlik Onayı : $(backtest.Durum)")
    println("-----------------------------------------------------------------")
    println("[2] OTONOM REJİM & DİNAMİK NAKİT TAMPON RADARI")
    println("    Otonom Anahtar Durumu    : $(rejim.anahtar_durumu)")
    println("    Aktif Piyasa Modu        : $(rejim.etiket)")
    println("    Karar Metrikleri         : $(rejim.metrik_ozeti)")
    println("    Otonom Nakit/PPF Tamponu : %$(round(tampon_orani*100, digits=1)) ($(round(sermaye * tampon_orani, digits=0)) TL @ %45 PPF)")
    println("-----------------------------------------------------------------")
    println("[3] PORTFÖY OPTİMİZASYONU — AĞIRLIK REBALANS TABLOSU")
    println("    Hisse      | Eski Pay | Yeni Hisse İçi | Toplam Sermaye Payı (Tampon Dahil)")
    for i in 1:length(hisseler)
        s_str = rpad(replace(hisseler[i], ".IS" => ""), 10)
        e_str = lpad("%$(round(mevcut_agirliklar[i]*100, digits=1))", 7)
        y_str = lpad("%$(round(opt_hisse_ici_w[i]*100, digits=1))", 13)
        ef_str = lpad("%$(round(efektif_w[i]*100, digits=1))", 14)
        println("    $s_str | $e_str  | $y_str  | $ef_str")
    end
    println("    $(rpad("NAKIT/PPF", 10)) |    %0.0  |             -  | $(lpad("%$(round(tampon_orani*100, digits=1))", 14))")
    println("-----------------------------------------------------------------")
    println("[4] İLERİ DÖNÜK MONTE CARLO RİSK METRİKLERİ (3 Gün / %99 Güven)")
    println("    10 Günlük %99 VaR        : $(round(sim.VaR, digits=2)) TL (%$(round(sim.VaR_Oran, digits=2)))   [Optimizasyon Öncesi: $(round(ham_sim.VaR, digits=2)) TL]")
    println("    10 Günlük %99 CVaR       : $(round(sim.CVaR, digits=2)) TL (%$(round(sim.CVaR_Oran, digits=2)))   [Optimizasyon Öncesi: $(round(ham_sim.CVaR, digits=2)) TL]")
    println("    En Derin Çöküş (250k)    : $(round(sim.En_Kotu, digits=2)) TL")
    println("    En Yüksek Ralli (250k)   : +$(round(sim.En_Iyi, digits=2)) TL")
    println("    Net Beklenen Getiri      : $(round(sim.Net_Beklenti, digits=2)) TL   [Optimizasyon Öncesi: $(round(ham_sim.Net_Beklenti, digits=2)) TL]")
    println("    Kârda Kalma Olasılığı    : %$(round(sim.Kazanma_Olas, digits=2))   [Optimizasyon Öncesi: %$(round(ham_sim.Kazanma_Olas, digits=2))]")
    
    senaryo_dagilimini_yazdir(sim.Net_PnL, sermaye, 5)
    
    println("-----------------------------------------------------------------")
    println("[7] KOŞULLU YÖN BEKLENTİSİ (Kâr veya Zarar Durumunda Ortalama Büyüklük)")
    println("    Kâr Yönü Koşullu Ort.    : +$(round(sim.Yogunluk.Kosullu_Kar, digits=2)) TL (Kâr olursa beklenen ortalama)")
    println("    Zarar Yönü Koşullu Ort.  : $(round(sim.Yogunluk.Kosullu_Zarar, digits=2)) TL (Zarar olursa beklenen ortalama)")
    println("    Kazanç / Kayıp Oranı     : $(round(sim.Yogunluk.Payoff_Orani, digits=2))x")
    println("-----------------------------------------------------------------")
    println("[8] MERKEZ YOĞUNLUK ÇEKİRDEĞİ (Uç Şoklar Hariç En Yoğun Orta %50 Bölge)")
    println("    Merkez %50 Çekirdek Bant : $(round(sim.Yogunluk.Q25, digits=2)) TL  <-->  +$(round(sim.Yogunluk.Q75, digits=2)) TL")
    println("    Çekirdek Ağırlık Merkezi : $(round(sim.Yogunluk.Cekirdek_Ort, digits=2)) TL (Orta %50 dilimin ortalaması)")
    println("=================================================================")
    
    interaktif_csv_kaydet(sim.Net_PnL, sim.Net_Son_Degerler, sermaye, "portfoy_optimizasyonu_250k.csv")

elseif secim == "3"
    println("\n>>> [3] OPTİMUM PORTFÖY OLUŞTURMA BAŞLATILIYOR (Bütçe: 1.000.000 TL | 50 Hisse Havuzu)...")
    havuz_getiriler, gecerli_havuz, havuz_fiyatlar = veri_cek_ve_temizle(bist_likit_havuz_50, lookback_window)
    println("    ✓ $(length(gecerli_havuz)) hisse kalibre ediliyor ve piyasa rejimine göre optimal sepet boyutu belirleniyor...")
    havuz_garch, havuz_artiklar = garch_kalibre_et(havuz_getiriler)
    havuz_kor = cor(havuz_artiklar)
    
    n_havuz = length(gecerli_havuz)
    skor_listesi = NamedTuple{(:sembol, :idx, :yillik_mu, :garch_vol, :ort_kor, :skor), Tuple{String, Int, Float64, Float64, Float64, Float64}}[]
    
    for i in 1:n_havuz
        p = havuz_garch[i]
        yillik_mu = p.mu * 252.0
        garch_vol = sqrt(p.son_varyans) * sqrt(252.0)
        ort_kor = mean([havuz_kor[i, j] for j in 1:n_havuz if j != i])
        kuyruk_kayip = abs(quantile(havuz_getiriler[:, i], 0.01))
        skor = (yillik_mu / max(garch_vol, 0.15)) - 0.45 * ort_kor - 2.5 * kuyruk_kayip
        push!(skor_listesi, (sembol=gecerli_havuz[i], idx=i, yillik_mu=yillik_mu, garch_vol=garch_vol, ort_kor=ort_kor, skor=skor))
    end
    sort!(skor_listesi, by = x -> x.skor, rev = true)
    
    # Piyasa geneli rejim & korelasyon yoğunluğuna göre hedef hisse sayısını (6 .. 15) otonom belirle
    havuz_esit_w = fill(1.0 / n_havuz, n_havuz)
    genel_rejim = otonom_rejim_belirle(havuz_getiriler, havuz_esit_w, havuz_garch)
    piyasa_ort_kor = (sum(havuz_kor) - n_havuz) / (n_havuz * (n_havuz - 1))
    pozitif_aday_sayisi = count(x -> x.skor > 0.05, skor_listesi)
    
    baz_hedef = if genel_rejim.tampon_orani >= 0.40
        13  # Yüksek alarmda tekil hisse riskini dağıtmak için daha geniş sepet (12-15)
    elseif genel_rejim.tampon_orani >= 0.20
        11  # Orta alarmda dengeli çeşitlendirme (10-12)
    else
        8   # Normal rejimde lider hisselere odaklanan daha konsantre sepet (6-9)
    end
    
    kor_eklemesi = piyasa_ort_kor > 0.45 ? 2 : (piyasa_ort_kor < 0.30 ? -1 : 0)
    hedef_hisse_sayisi = clamp(baz_hedef + kor_eklemesi, 6, min(15, max(6, pozitif_aday_sayisi)))
    
    # İkiz hareket eden (korelasyonu > 0.72 olan) hisseleri filtreleyerek seç
    secilenler = eltype(skor_listesi)[]
    for aday in skor_listesi
        length(secilenler) >= hedef_hisse_sayisi && break
        cok_benzer = any(s -> havuz_kor[aday.idx, s.idx] > 0.72, secilenler)
        if !cok_benzer
            push!(secilenler, aday)
        end
    end
    # Eğer benzerlik filtresi hedef sayının altında bıraktıysa kalan en yüksek skorlularla tamamla
    if length(secilenler) < hedef_hisse_sayisi
        for aday in skor_listesi
            length(secilenler) >= hedef_hisse_sayisi && break
            if !(aday in secilenler)
                push!(secilenler, aday)
            end
        end
    end
    
    secilen_idx = [x.idx for x in secilenler]
    hisseler = [x.sembol for x in secilenler]
    fiyatlar = havuz_fiyatlar[secilen_idx]
    getiriler = havuz_getiriler[:, secilen_idx]
    garch_params = havuz_garch[secilen_idx]
    normal_kor = cor(havuz_artiklar[:, secilen_idx])
    
    esit_w = fill(1.0 / length(hisseler), length(hisseler))
    rejim = otonom_rejim_belirle(getiriler, esit_w, garch_params)
    
    ham_stres_kor = clamp.(normal_kor .* rejim.kor_carpani, -0.98, 0.98)
    ham_stres_kor[diagind(ham_stres_kor)] .= 1.0
    gecerli_stres_kor = en_yakin_korelasyon_matrisi(ham_stres_kor)
    
    opt_w = agirlik_optimize_et(garch_params, gecerli_stres_kor, esit_w)
    
    # Tam Rejim Koruması: Alarm seviyesine göre PPF tamponunu baştan ayır
    tampon_orani = rejim.tampon_orani
    hisse_butcesi = sermaye * (1.0 - tampon_orani)
    
    hedef_tutarlar = hisse_butcesi .* opt_w
    adetler = floor.(Int, hedef_tutarlar ./ fiyatlar)
    gerceklesen_tutarlar = adetler .* fiyatlar
    toplam_hisse_tutari = sum(gerceklesen_tutarlar)
    kalan_nakit = sermaye - toplam_hisse_tutari
    
    gercek_hisse_agirliklari = gerceklesen_tutarlar ./ sermaye
    kalan_nakit_orani = kalan_nakit / sermaye
    
    backtest = kupiec_backtest(getiriler, gercek_hisse_agirliklari ./ sum(gercek_hisse_agirliklari), garch_params, normal_kor)
    sim = v4_3_risk_simulasyonu(getiriler, garch_params, normal_kor, rejim, gecerli_stres_kor, gercek_hisse_agirliklari, kalan_nakit_orani, sermaye)
    
    println("\n=================================================================")
    println("   TAM REJİM KORUMALI OPTİMUM PORTFÖY & V4.3 RİSK RAPORU         ")
    println("=================================================================")
    println("[0] OTONOM PORTFÖY KURULUM REÇETESİ ($(length(hisseler)) Hisse Seçildi | Ort. Piyasa Kor: $(round(piyasa_ort_kor, digits=2)))")
    println("    Hisse    | Son Fiyat  | Adet (Lot) | Toplam Tutar  | Portföy Payı | Skor")
    for i in 1:length(hisseler)
        h_str = rpad(replace(hisseler[i], ".IS" => ""), 8)
        f_str = lpad("$(round(fiyatlar[i], digits=2)) TL", 10)
        a_str = lpad("$(adetler[i]) adet", 10)
        t_str = lpad("$(round(gerceklesen_tutarlar[i], digits=2)) TL", 13)
        p_str = lpad("%$(round(gercek_hisse_agirliklari[i]*100, digits=2))", 11)
        sk_str = lpad("$(round(secilenler[i].skor, digits=3))", 6)
        println("    $h_str | $f_str | $a_str | $t_str | $p_str | $sk_str")
    end
    println("    -------------------------------------------------------------")
    println("    Toplam Hisse Alımı       : $(round(toplam_hisse_tutari, digits=2)) TL (%$(round((toplam_hisse_tutari/sermaye)*100, digits=2)))")
    println("    Rejim Tamponu + Küsurat (PPF): $(round(kalan_nakit, digits=2)) TL (%$(round(kalan_nakit_orani*100, digits=2))) [Hedef Tampon: %$(round(tampon_orani*100, digits=0)) @ %45 PPF]")
    println("-----------------------------------------------------------------")
    println("[1] KUPIEC POF BACKTEST (Son $(backtest.Test_Gunu) İşlem Günü Denetimi)")
    println("    Beklenen İhlal Sayısı    : $(backtest.Beklenen_Ihlal) gün (%1)")
    println("    Gerçekleşen İhlal Sayısı : $(backtest.Gerceklesen_Ihlal) gün")
    println("    LR İstatistiği / P-Değeri: $(backtest.LR_Istatistigi) (p = $(backtest.P_Degeri))")
    println("    Model Güvenilirlik Onayı : $(backtest.Durum)")
    println("-----------------------------------------------------------------")
    println("[2] OTONOM REJİM & HABER ANAHTARI RADARI")
    println("    Otonom Anahtar Durumu    : $(rejim.anahtar_durumu)")
    println("    Aktif Piyasa Modu        : $(rejim.etiket)")
    println("    Karar Metrikleri         : $(rejim.metrik_ozeti)")
    println("-----------------------------------------------------------------")
    println("[3] İLERİ DÖNÜK MONTE CARLO RİSK METRİKLERİ (3 Gün / %99 Güven)")
    println("    10 Günlük %99 VaR        : $(round(sim.VaR, digits=2)) TL (%$(round(sim.VaR_Oran, digits=2)))")
    println("    10 Günlük %99 CVaR       : $(round(sim.CVaR, digits=2)) TL (%$(round(sim.CVaR_Oran, digits=2)))")
    println("    En Derin Çöküş (250k)    : $(round(sim.En_Kotu, digits=2)) TL")
    println("    En Yüksek Ralli (250k)   : +$(round(sim.En_Iyi, digits=2)) TL")
    println("    Net Beklenen Getiri (Tüm Olasılıkların Ortalaması) : $(round(sim.Net_Beklenti, digits=2)) TL")
    println("    Kârda Kalma Olasılığı    : %$(round(sim.Kazanma_Olas, digits=2))")
    
    senaryo_dagilimini_yazdir(sim.Net_PnL, sermaye, 4)
    
    println("-----------------------------------------------------------------")
    println("[6] KOŞULLU YÖN BEKLENTİSİ (Kâr veya Zarar Durumunda Ortalama Büyüklük)")
    println("    Kâr Yönü Koşullu Ort.    : +$(round(sim.Yogunluk.Kosullu_Kar, digits=2)) TL (Kâr olursa beklenen ortalama)")
    println("    Zarar Yönü Koşullu Ort.  : $(round(sim.Yogunluk.Kosullu_Zarar, digits=2)) TL (Zarar olursa beklenen ortalama)")
    println("    Kazanç / Kayıp Oranı     : $(round(sim.Yogunluk.Payoff_Orani, digits=2))x")
    println("-----------------------------------------------------------------")
    println("[7] MERKEZ YOĞUNLUK ÇEKİRDEĞİ (Uç Şoklar Hariç En Yoğun Orta %50 Bölge)")
    println("    Merkez %50 Çekirdek Bant : $(round(sim.Yogunluk.Q25, digits=2)) TL  <-->  +$(round(sim.Yogunluk.Q75, digits=2)) TL")
    println("    Çekirdek Ağırlık Merkezi : $(round(sim.Yogunluk.Cekirdek_Ort, digits=2)) TL (Orta %50 dilimin ortalaması)")
    println("=================================================================")
    
    interaktif_csv_kaydet(sim.Net_PnL, sim.Net_Son_Degerler, sermaye, "optimum_portfoy_250k.csv")

else
    println("\n>>> [1] PORTFÖY RİSK ANALİZİ BAŞLATILIYOR (V4.3 Çekirdeği)...")
    getiriler, hisseler, _ = veri_cek_ve_temizle(mevcut_sepet, lookback_window)
    garch_params, artiklar = garch_kalibre_et(getiriler)
    normal_kor = cor(artiklar)
    
    backtest = kupiec_backtest(getiriler, mevcut_agirliklar, garch_params, normal_kor)
    rejim = otonom_rejim_belirle(getiriler, mevcut_agirliklar, garch_params)
    
    ham_stres_kor = clamp.(normal_kor .* rejim.kor_carpani, -0.98, 0.98)
    ham_stres_kor[diagind(ham_stres_kor)] .= 1.0
    gecerli_stres_kor = en_yakin_korelasyon_matrisi(ham_stres_kor)
    
    sim = v4_3_risk_simulasyonu(getiriler, garch_params, normal_kor, rejim, gecerli_stres_kor, mevcut_agirliklar .* 0.84791, 0.15209, sermaye)
    
    println("\n=================================================================")
    println("   KURUMSAL BIST 100 OTONOM RİSK RAPORU (V4.3 / V4.5 - MOD 1)     ")
    println("=================================================================")
    println("[1] KUPIEC POF BACKTEST (Son $(backtest.Test_Gunu) İşlem Günü Denetimi)")
    println("    Beklenen İhlal Sayısı    : $(backtest.Beklenen_Ihlal) gün (%1)")
    println("    Gerçekleşen İhlal Sayısı : $(backtest.Gerceklesen_Ihlal) gün")
    println("    LR İstatistiği / P-Değeri: $(backtest.LR_Istatistigi) (p = $(backtest.P_Degeri))")
    println("    Model Güvenilirlik Onayı : $(backtest.Durum)")
    println("-----------------------------------------------------------------")
    println("[2] OTONOM REJİM & HABER ANAHTARI RADARI")
    println("    Otonom Anahtar Durumu    : $(rejim.anahtar_durumu)")
    println("    Aktif Piyasa Modu        : $(rejim.etiket)")
    println("    Karar Metrikleri         : $(rejim.metrik_ozeti)")
    println("-----------------------------------------------------------------")
    println("[3] İLERİ DÖNÜK MONTE CARLO RİSK METRİKLERİ (3 Gün / %99 Güven)")
    println("    10 Günlük %99 VaR        : $(round(sim.VaR, digits=2)) TL (%$(round(sim.VaR_Oran, digits=2)))")
    println("    10 Günlük %99 CVaR       : $(round(sim.CVaR, digits=2)) TL (%$(round(sim.CVaR_Oran, digits=2)))")
    println("    En Derin Çöküş (250k)    : $(round(sim.En_Kotu, digits=2)) TL")
    println("    En Yüksek Ralli (250k)   : +$(round(sim.En_Iyi, digits=2)) TL")
    println("    Net Beklenen Getiri (Tüm Olasılıkların Ortalaması) : $(round(sim.Net_Beklenti, digits=2)) TL")
    println("    Kârda Kalma Olasılığı    : %$(round(sim.Kazanma_Olas, digits=2))")
    
    senaryo_dagilimini_yazdir(sim.Net_PnL, sermaye, 4)
    
    println("-----------------------------------------------------------------")
    println("[6] KOŞULLU YÖN BEKLENTİSİ (Kâr veya Zarar Durumunda Ortalama Büyüklük)")
    println("    Kâr Yönü Koşullu Ort.    : +$(round(sim.Yogunluk.Kosullu_Kar, digits=2)) TL (Kâr olursa beklenen ortalama)")
    println("    Zarar Yönü Koşullu Ort.  : $(round(sim.Yogunluk.Kosullu_Zarar, digits=2)) TL (Zarar olursa beklenen ortalama)")
    println("    Kazanç / Kayıp Oranı     : $(round(sim.Yogunluk.Payoff_Orani, digits=2))x")
    println("-----------------------------------------------------------------")
    println("[7] MERKEZ YOĞUNLUK ÇEKİRDEĞİ (Uç Şoklar Hariç En Yoğun Orta %50 Bölge)")
    println("    Merkez %50 Çekirdek Bant : $(round(sim.Yogunluk.Q25, digits=2)) TL  <-->  +$(round(sim.Yogunluk.Q75, digits=2)) TL")
    println("    Çekirdek Ağırlık Merkezi : $(round(sim.Yogunluk.Cekirdek_Ort, digits=2)) TL (Orta %50 dilimin ortalaması)")
    println("=================================================================")
    
    interaktif_csv_kaydet(sim.Net_PnL, sim.Net_Son_Degerler, sermaye, "risk_analizi_250k.csv")
end
