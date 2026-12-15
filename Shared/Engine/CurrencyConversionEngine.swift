import Foundation

public enum DisplayCurrency: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case usd
    case cny
    case jpy
    case eur

    public var id: String { rawValue }

    public var code: String {
        switch self {
        case .usd: return "USD"
        case .cny: return "CNY"
        case .jpy: return "JPY"
        case .eur: return "EUR"
        }
    }

    public var symbol: String {
        switch self {
        case .usd: return "$"
        case .cny: return "¥"
        case .jpy: return "JP¥"
        case .eur: return "€"
        }
    }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .usd: return isChinese ? "美元" : "USD"
        case .cny: return isChinese ? "人民币" : "CNY"
        case .jpy: return isChinese ? "日元" : "JPY"
        case .eur: return isChinese ? "欧元" : "EUR"
        }
    }
}

public struct CurrencyConversionResult: Hashable, Sendable {
    public let currency: DisplayCurrency
    public let convertedPrice: Double
    public let formattedPrice: String
    public let fxRateCaption: String
    public let gramPriceFormatted: String?
    public let gramPriceEN: String?

    public init(
        currency: DisplayCurrency,
        convertedPrice: Double,
        formattedPrice: String,
        fxRateCaption: String,
        gramPriceFormatted: String?,
        gramPriceEN: String?
    ) {
        self.currency = currency
        self.convertedPrice = convertedPrice
        self.formattedPrice = formattedPrice
        self.fxRateCaption = fxRateCaption
        self.gramPriceFormatted = gramPriceFormatted
        self.gramPriceEN = gramPriceEN
    }

    public func gramCaption(isChinese: Bool) -> String? {
        isChinese ? gramPriceFormatted : gramPriceEN
    }
}

public enum CurrencyConversionEngine: Sendable {
    public static let troyOunceGrams: Double = 31.1034768

    public static let supportedAssets: Set<MacroAssetID> = [
        .gold, .silver, .wti, .natgas, .copper,
        .btc, .eth, .sol,
        .tlt, .lqd, .hyg, .tip,
        .eem, .xlf,
        .nvda, .aapl, .msft, .tsla, .tsm, .amzn
    ]

    public static func supports(_ asset: MacroAssetID) -> Bool {
        supportedAssets.contains(asset)
    }

    public static func ratePerUSD(
        for currency: DisplayCurrency,
        snapshot: MarketSnapshot
    ) -> Double {
        switch currency {
        case .usd:
            return 1.0
        case .cny:
            let raw = snapshot.quote(for: .usdcny)?.price ?? MacroAssetID.usdcny.fallbackPrice
            return (raw.isFinite && raw > 0.0) ? raw : MacroAssetID.usdcny.fallbackPrice
        case .jpy:
            let raw = snapshot.quote(for: .usdjpy)?.price ?? MacroAssetID.usdjpy.fallbackPrice
            return (raw.isFinite && raw > 0.0) ? raw : MacroAssetID.usdjpy.fallbackPrice
        case .eur:
            let raw = snapshot.quote(for: .eurusd)?.price ?? MacroAssetID.eurusd.fallbackPrice
            let finiteEurUsd = raw.isFinite ? raw : MacroAssetID.eurusd.fallbackPrice
            return 1.0 / max(finiteEurUsd, 0.2)
        }
    }

    public static func convert(
        asset: MacroAssetID,
        priceUSD: Double,
        snapshot: MarketSnapshot,
        to currency: DisplayCurrency
    ) -> CurrencyConversionResult {
        let safePriceUSD = priceUSD.isFinite ? priceUSD : 0.0
        let rate = ratePerUSD(for: currency, snapshot: snapshot)
        let converted = safePriceUSD * rate

        let decimals: Int
        if currency == .jpy && abs(converted) >= 1_000.0 {
            decimals = 0
        } else if abs(converted) >= 10_000.0 {
            decimals = 0
        } else if abs(converted) >= 1_000.0 {
            decimals = 1
        } else {
            decimals = 2
        }

        let formattedNumber = MacroFormatting.grouped(converted, decimals: decimals)
        let formattedPrice = "\(currency.symbol)\(formattedNumber)"

        let fxCaption: String
        switch currency {
        case .usd:
            fxCaption = "1:1 USD"
        case .cny:
            fxCaption = String(format: "FX %.2f CNY/USD", rate)
        case .jpy:
            fxCaption = String(format: "FX %.1f JPY/USD", rate)
        case .eur:
            fxCaption = String(format: "FX %.3f EUR/USD", rate)
        }

        let gramZH: String?
        let gramEN: String?
        if currency == .cny && (asset == .gold || asset == .silver) {
            let perGram = converted / troyOunceGrams
            if asset == .gold {
                gramZH = String(format: "¥%.1f/克", perGram)
                gramEN = String(format: "¥%.1f/g", perGram)
            } else {
                gramZH = String(format: "¥%.2f/克", perGram)
                gramEN = String(format: "¥%.2f/g", perGram)
            }
        } else {
            gramZH = nil
            gramEN = nil
        }

        return CurrencyConversionResult(
            currency: currency,
            convertedPrice: converted,
            formattedPrice: formattedPrice,
            fxRateCaption: fxCaption,
            gramPriceFormatted: gramZH,
            gramPriceEN: gramEN
        )
    }
}
