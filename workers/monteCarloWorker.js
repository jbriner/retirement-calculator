// Monte Carlo Simulation Web Worker
// This worker performs the heavy computational work of running thousands of retirement scenarios

class MonteCarloSimulator {
  constructor() {
    this.scenarios = [];
  }

  // Generate a random number from normal distribution (Box-Muller transform)
  normalRandom(mean = 0, standardDeviation = 1) {
    let u = 0, v = 0;
    while(u === 0) u = Math.random(); // Converting [0,1) to (0,1)
    while(v === 0) v = Math.random();
    
    const z = Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v);
    return z * standardDeviation + mean;
  }

  // Generate annual returns with volatility
  generateAnnualReturn(expectedReturn, volatility) {
    // Convert percentage to decimal
    const mean = expectedReturn / 100;
    const stdDev = volatility / 100;
    
    // Generate return from normal distribution
    const return_ = this.normalRandom(mean, stdDev);
    
    // Limit extreme returns (keep within reasonable bounds)
    return Math.max(-0.5, Math.min(0.5, return_));
  }

  // Generate inflation rate with some variability
  generateInflationRate(expectedInflation) {
    const mean = expectedInflation / 100;
    const stdDev = 0.01; // 1% standard deviation
    return Math.max(0, this.normalRandom(mean, stdDev));
  }

  // Run a single retirement scenario
  runSingleScenario(params) {
    const {
      currentAge,
      retirementAge,
      lifeExpectancy,
      currentAssets,
      annualContribution,
      expectedReturn,
      volatility,
      expectedInflation,
      retirementIncome,
      socialSecurityBenefit,
      healthcareCosts
    } = params;

    let balance = currentAssets;
    let age = currentAge;
    let year = 0;
    const projections = [];
    let success = true;

    // Accumulation phase
    while (age < retirementAge && age < lifeExpectancy) {
      const annualReturn = this.generateAnnualReturn(expectedReturn, volatility);
      const inflationRate = this.generateInflationRate(expectedInflation);
      
      // Calculate growth
      const growth = balance * annualReturn;
      
      // Add contributions (adjusted for inflation if it's a future year)
      const inflationAdjustedContribution = annualContribution * Math.pow(1 + inflationRate, year);
      
      balance = balance + growth + inflationAdjustedContribution;
      
      projections.push({
        year: year,
        age: age,
        balance: balance,
        return: annualReturn,
        contribution: inflationAdjustedContribution,
        growth: growth
      });

      age++;
      year++;
    }

    // Distribution phase
    while (age < lifeExpectancy) {
      const annualReturn = this.generateAnnualReturn(expectedReturn * 0.8, volatility); // More conservative in retirement
      const inflationRate = this.generateInflationRate(expectedInflation);
      
      // Calculate growth
      const growth = balance * annualReturn;
      
      // Calculate withdrawals (inflation adjusted)
      const inflationAdjustedIncome = retirementIncome * Math.pow(1 + inflationRate, year);
      const totalWithdrawal = inflationAdjustedIncome + socialSecurityBenefit + healthcareCosts;
      
      balance = balance + growth - totalWithdrawal;
      
      projections.push({
        year: year,
        age: age,
        balance: balance,
        return: annualReturn,
        withdrawal: totalWithdrawal,
        growth: growth
      });

      // Check if we've run out of money
      if (balance <= 0) {
        success = false;
        break;
      }

      age++;
      year++;
    }

    return {
      success: success,
      finalBalance: Math.max(0, balance),
      yearsLasted: age - currentAge,
      projections: projections
    };
  }

  // Run the full Monte Carlo simulation
  runSimulation(params, numScenarios = 1000) {
    const results = [];
    const progressInterval = Math.floor(numScenarios / 20); // Report progress every 5%

    for (let i = 0; i < numScenarios; i++) {
      const result = this.runSingleScenario(params);
      results.push(result);

      // Report progress
      if (i % progressInterval === 0) {
        self.postMessage({
          type: 'progress',
          progress: (i / numScenarios),
          current: i,
          total: numScenarios
        });
      }
    }

    // Calculate statistics
    const successfulScenarios = results.filter(r => r.success);
    const finalBalances = results.map(r => r.finalBalance).sort((a, b) => a - b);
    const successRate = successfulScenarios.length / numScenarios;

    // Calculate percentiles
    const getPercentile = (arr, percentile) => {
      const index = Math.floor((percentile / 100) * arr.length);
      return arr[Math.min(index, arr.length - 1)];
    };

    const statistics = {
      successProbability: successRate,
      scenarios: numScenarios,
      successfulScenarios: successfulScenarios.length,
      medianBalance: getPercentile(finalBalances, 50),
      averageBalance: finalBalances.reduce((sum, balance) => sum + balance, 0) / finalBalances.length,
      confidenceIntervals: {
        '5%': getPercentile(finalBalances, 5),
        '10%': getPercentile(finalBalances, 10),
        '25%': getPercentile(finalBalances, 25),
        '75%': getPercentile(finalBalances, 75),
        '90%': getPercentile(finalBalances, 90),
        '95%': getPercentile(finalBalances, 95)
      },
      distribution: this.calculateDistribution(finalBalances),
      yearsAnalyzed: params.lifeExpectancy - params.currentAge
    };

    return {
      statistics,
      scenarios: results.slice(0, 10) // Return first 10 scenarios for detailed analysis
    };
  }

  // Calculate distribution for histogram
  calculateDistribution(balances) {
    const ranges = [
      { min: 0, max: 250000, label: '$0-250K' },
      { min: 250000, max: 500000, label: '$250K-500K' },
      { min: 500000, max: 750000, label: '$500K-750K' },
      { min: 750000, max: 1000000, label: '$750K-1M' },
      { min: 1000000, max: 1500000, label: '$1M-1.5M' },
      { min: 1500000, max: 2000000, label: '$1.5M-2M' },
      { min: 2000000, max: Infinity, label: '$2M+' }
    ];

    return ranges.map(range => {
      const count = balances.filter(balance => 
        balance >= range.min && balance < range.max
      ).length;
      
      return {
        range: range.label,
        count: count,
        percentage: Math.round((count / balances.length) * 100)
      };
    });
  }
}

// Web Worker message handler
self.onmessage = function(e) {
  const { type, data } = e.data;

  if (type === 'START_SIMULATION') {
    const simulator = new MonteCarloSimulator();
    
    try {
      const results = simulator.runSimulation(data.params, data.numScenarios || 1000);
      
      self.postMessage({
        type: 'SIMULATION_COMPLETE',
        results: results
      });
    } catch (error) {
      self.postMessage({
        type: 'SIMULATION_ERROR',
        error: error.message
      });
    }
  }
};