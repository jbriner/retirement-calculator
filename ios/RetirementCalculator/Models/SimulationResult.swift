import Foundation

/// One year of a projected scenario.
struct ProjectionPoint: Identifiable, Equatable {
    let id = UUID()
    let year: Int
    let age: Int
    let balance: Double
}

/// A single completed scenario run.
struct ScenarioResult: Identifiable, Equatable {
    let id = UUID()
    let success: Bool
    let finalBalance: Double
    let yearsLasted: Int
    let projections: [ProjectionPoint]
}

/// A bucket in the final-balance distribution histogram.
struct DistributionBucket: Identifiable, Equatable {
    let id = UUID()
    let range: String
    let count: Int
    let percentage: Int
}

/// Aggregate statistics across all simulated scenarios.
struct SimulationStatistics: Equatable {
    let successProbability: Double
    let scenarios: Int
    let successfulScenarios: Int
    let medianBalance: Double
    let averageBalance: Double
    let confidenceIntervals: [(label: String, value: Double)]
    let distribution: [DistributionBucket]
    let yearsAnalyzed: Int

    static func == (lhs: SimulationStatistics, rhs: SimulationStatistics) -> Bool {
        lhs.successProbability == rhs.successProbability &&
        lhs.scenarios == rhs.scenarios &&
        lhs.medianBalance == rhs.medianBalance &&
        lhs.averageBalance == rhs.averageBalance &&
        lhs.distribution == rhs.distribution
    }
}

/// Full result returned from a simulation run.
struct SimulationResult: Equatable {
    let statistics: SimulationStatistics
    /// A representative median scenario, used for the projection chart.
    let medianScenario: ScenarioResult?
}
