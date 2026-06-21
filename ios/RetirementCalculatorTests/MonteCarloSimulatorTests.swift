import XCTest
@testable import RetirementCalculator

final class MonteCarloSimulatorTests: XCTestCase {

    func testSuccessProbabilityIsAValidFraction() {
        let sim = MonteCarloSimulator()
        var inputs = RetirementInputs()
        inputs.numScenarios = 500
        let result = sim.run(inputs)

        XCTAssertGreaterThanOrEqual(result.statistics.successProbability, 0)
        XCTAssertLessThanOrEqual(result.statistics.successProbability, 1)
        XCTAssertEqual(result.statistics.scenarios, 500)
    }

    func testStrongPlanOutperformsWeakPlan() {
        let sim = MonteCarloSimulator()

        var strong = RetirementInputs()
        strong.currentAssets = 1_000_000
        strong.annualContribution = 50_000
        strong.retirementIncome = 30_000
        strong.numScenarios = 1_000

        var weak = RetirementInputs()
        weak.currentAssets = 5_000
        weak.annualContribution = 1_000
        weak.retirementIncome = 90_000
        weak.numScenarios = 1_000

        let strongResult = sim.run(strong)
        let weakResult = sim.run(weak)

        XCTAssertGreaterThan(strongResult.statistics.successProbability,
                             weakResult.statistics.successProbability)
    }

    func testDistributionPercentagesSumNear100() {
        let sim = MonteCarloSimulator()
        var inputs = RetirementInputs()
        inputs.numScenarios = 1_000
        let result = sim.run(inputs)

        let total = result.statistics.distribution.reduce(0) { $0 + $1.percentage }
        // Rounding can drift a few points either way.
        XCTAssertTrue((95...105).contains(total), "Distribution summed to \(total)%")
    }

    func testValidationCatchesBadAges() {
        var inputs = RetirementInputs()
        inputs.retirementAge = 25
        inputs.currentAge = 30
        XCTAssertNotNil(inputs.validationError)
    }
}
