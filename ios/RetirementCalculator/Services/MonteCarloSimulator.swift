import Foundation

/// Swift port of `workers/monteCarloWorker.js`.
///
/// Runs thousands of retirement scenarios using normally-distributed annual
/// returns and inflation, then aggregates success probability and balance
/// percentiles. The math mirrors the web worker line-for-line so results are
/// directly comparable.
struct MonteCarloSimulator {

    // MARK: - Random helpers

    /// Box-Muller transform: a sample from N(mean, standardDeviation).
    private func normalRandom(mean: Double = 0, standardDeviation: Double = 1) -> Double {
        var u = 0.0
        var v = 0.0
        while u == 0 { u = Double.random(in: 0..<1) }
        while v == 0 { v = Double.random(in: 0..<1) }
        let z = sqrt(-2 * log(u)) * cos(2 * Double.pi * v)
        return z * standardDeviation + mean
    }

    /// Annual return drawn from N(return, volatility), clamped to [-50%, +50%].
    private func generateAnnualReturn(expectedReturn: Double, volatility: Double) -> Double {
        let mean = expectedReturn / 100
        let stdDev = volatility / 100
        let value = normalRandom(mean: mean, standardDeviation: stdDev)
        return max(-0.5, min(0.5, value))
    }

    /// Inflation rate drawn from N(inflation, 1%), floored at 0.
    private func generateInflationRate(expectedInflation: Double) -> Double {
        let mean = expectedInflation / 100
        let stdDev = 0.01
        return max(0, normalRandom(mean: mean, standardDeviation: stdDev))
    }

    // MARK: - Single scenario

    private func runSingleScenario(_ params: RetirementInputs) -> ScenarioResult {
        var balance = params.currentAssets
        var age = Int(params.currentAge)
        var year = 0
        var projections: [ProjectionPoint] = []
        var success = true

        let retirementAge = Int(params.retirementAge)
        let lifeExpectancy = Int(params.lifeExpectancy)

        // Accumulation phase
        while age < retirementAge && age < lifeExpectancy {
            let annualReturn = generateAnnualReturn(expectedReturn: params.expectedReturn,
                                                    volatility: params.volatility)
            let inflationRate = generateInflationRate(expectedInflation: params.expectedInflation)

            let growth = balance * annualReturn
            let inflationAdjustedContribution = params.annualContribution * pow(1 + inflationRate, Double(year))
            balance = balance + growth + inflationAdjustedContribution

            projections.append(ProjectionPoint(year: year, age: age, balance: balance))
            age += 1
            year += 1
        }

        // Distribution phase — slightly more conservative returns in retirement.
        while age < lifeExpectancy {
            let annualReturn = generateAnnualReturn(expectedReturn: params.expectedReturn * 0.8,
                                                    volatility: params.volatility)
            let inflationRate = generateInflationRate(expectedInflation: params.expectedInflation)

            let growth = balance * annualReturn
            let inflationAdjustedIncome = params.retirementIncome * pow(1 + inflationRate, Double(year))
            let totalWithdrawal = inflationAdjustedIncome + params.socialSecurityBenefit + params.healthcareCosts
            balance = balance + growth - totalWithdrawal

            projections.append(ProjectionPoint(year: year, age: age, balance: balance))

            if balance <= 0 {
                success = false
                break
            }
            age += 1
            year += 1
        }

        return ScenarioResult(success: success,
                              finalBalance: max(0, balance),
                              yearsLasted: age - Int(params.currentAge),
                              projections: projections)
    }

    // MARK: - Full simulation

    /// Run the full simulation. `onProgress` is reported in [0, 1] roughly every 5%.
    func run(_ params: RetirementInputs,
             onProgress: ((Double) -> Void)? = nil) -> SimulationResult {
        let numScenarios = max(1, params.numScenarios)
        var results: [ScenarioResult] = []
        results.reserveCapacity(numScenarios)
        let progressInterval = max(1, numScenarios / 20)

        for i in 0..<numScenarios {
            results.append(runSingleScenario(params))
            if i % progressInterval == 0 {
                onProgress?(Double(i) / Double(numScenarios))
            }
        }
        onProgress?(1)

        let successful = results.filter { $0.success }
        let finalBalances = results.map { $0.finalBalance }.sorted()
        let successRate = Double(successful.count) / Double(numScenarios)

        func percentile(_ arr: [Double], _ p: Double) -> Double {
            guard !arr.isEmpty else { return 0 }
            let index = Int((p / 100) * Double(arr.count))
            return arr[min(index, arr.count - 1)]
        }

        let average = finalBalances.isEmpty ? 0 :
            finalBalances.reduce(0, +) / Double(finalBalances.count)

        let confidenceIntervals: [(label: String, value: Double)] = [
            ("5%", percentile(finalBalances, 5)),
            ("10%", percentile(finalBalances, 10)),
            ("25%", percentile(finalBalances, 25)),
            ("75%", percentile(finalBalances, 75)),
            ("90%", percentile(finalBalances, 90)),
            ("95%", percentile(finalBalances, 95)),
        ]

        let statistics = SimulationStatistics(
            successProbability: successRate,
            scenarios: numScenarios,
            successfulScenarios: successful.count,
            medianBalance: percentile(finalBalances, 50),
            averageBalance: average,
            confidenceIntervals: confidenceIntervals,
            distribution: calculateDistribution(finalBalances),
            yearsAnalyzed: Int(params.lifeExpectancy - params.currentAge)
        )

        // Pick the scenario whose final balance is closest to the median, to show a
        // representative trajectory in the projection chart.
        let medianBalance = statistics.medianBalance
        let medianScenario = results.min(by: {
            abs($0.finalBalance - medianBalance) < abs($1.finalBalance - medianBalance)
        })

        return SimulationResult(statistics: statistics, medianScenario: medianScenario)
    }

    // MARK: - Distribution

    private func calculateDistribution(_ balances: [Double]) -> [DistributionBucket] {
        let ranges: [(min: Double, max: Double, label: String)] = [
            (0, 250_000, "$0–250K"),
            (250_000, 500_000, "$250–500K"),
            (500_000, 750_000, "$500–750K"),
            (750_000, 1_000_000, "$750K–1M"),
            (1_000_000, 1_500_000, "$1–1.5M"),
            (1_500_000, 2_000_000, "$1.5–2M"),
            (2_000_000, .infinity, "$2M+"),
        ]
        let total = max(1, balances.count)
        return ranges.map { range in
            let count = balances.filter { $0 >= range.min && $0 < range.max }.count
            return DistributionBucket(range: range.label,
                                      count: count,
                                      percentage: Int((Double(count) / Double(total) * 100).rounded()))
        }
    }
}
