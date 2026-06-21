import Foundation

/// Risk presets map onto an expected return / volatility pair, mirroring the
/// web app's risk-tolerance behavior (conservative 5.5%, moderate 7%, aggressive 9%).
enum RiskTolerance: String, CaseIterable, Identifiable, Codable {
    case conservative
    case moderate
    case aggressive

    var id: String { rawValue }

    var label: String {
        switch self {
        case .conservative: return "Conservative"
        case .moderate: return "Moderate"
        case .aggressive: return "Aggressive"
        }
    }

    /// Expected annual return (percent) associated with the preset.
    var expectedReturn: Double {
        switch self {
        case .conservative: return 5.5
        case .moderate: return 7.0
        case .aggressive: return 9.0
        }
    }

    /// Expected annual volatility (percent) associated with the preset.
    var volatility: Double {
        switch self {
        case .conservative: return 10.0
        case .moderate: return 15.0
        case .aggressive: return 20.0
        }
    }
}

/// All inputs that drive a Monte Carlo retirement projection.
///
/// Field semantics match `workers/monteCarloWorker.js` so the Swift port
/// produces equivalent results to the web calculator.
struct RetirementInputs: Codable, Equatable {
    // Demographics
    var currentAge: Double = 30
    var retirementAge: Double = 65
    var lifeExpectancy: Double = 85

    // Accumulation
    var currentAssets: Double = 50_000
    var annualContribution: Double = 15_000

    // Market assumptions
    var riskTolerance: RiskTolerance = .moderate
    var expectedReturn: Double = 7
    var volatility: Double = 15
    var expectedInflation: Double = 3

    // Retirement spending
    var retirementIncome: Double = 60_000
    var socialSecurityBenefit: Double = 25_000
    var healthcareCosts: Double = 8_000

    // Simulation
    var numScenarios: Int = 1_000

    /// Apply a risk preset, updating the derived return/volatility values.
    mutating func apply(_ tolerance: RiskTolerance) {
        riskTolerance = tolerance
        expectedReturn = tolerance.expectedReturn
        volatility = tolerance.volatility
    }

    /// Basic sanity validation. Returns a human-readable error, or nil if valid.
    var validationError: String? {
        if retirementAge <= currentAge {
            return "Retirement age must be greater than current age."
        }
        if lifeExpectancy <= retirementAge {
            return "Life expectancy must be greater than retirement age."
        }
        if expectedReturn <= 0 {
            return "Expected return must be positive."
        }
        if expectedInflation < 0 {
            return "Inflation rate must be positive."
        }
        return nil
    }
}
