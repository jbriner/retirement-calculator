import Foundation

/// Shared currency / percent formatting helpers.
enum Format {
    static let currency: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.maximumFractionDigits = 0
        return f
    }()

    /// Compact currency, e.g. $1.2M, $250K.
    static func compactCurrency(_ value: Double) -> String {
        let abs = Swift.abs(value)
        let sign = value < 0 ? "-" : ""
        switch abs {
        case 1_000_000...:
            return "\(sign)$\(trim(abs / 1_000_000))M"
        case 1_000...:
            return "\(sign)$\(trim(abs / 1_000))K"
        default:
            return "\(sign)$\(Int(abs))"
        }
    }

    static func dollars(_ value: Double) -> String {
        currency.string(from: NSNumber(value: value)) ?? "$0"
    }

    static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }

    private static func trim(_ value: Double) -> String {
        value >= 10 ? String(Int(value.rounded())) : String(format: "%.1f", value)
    }
}
