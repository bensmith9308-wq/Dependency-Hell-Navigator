# Dependency-Hell-Navigator

A smart contract system for visualizing and managing dependency complexity in modern development projects.

## Overview

Dependency-Hell-Navigator is a blockchain-based solution that tracks and analyzes the dependency chains in software projects. This system helps developers understand the true cost and risk of their dependency trees by providing insights into installation times, breaking changes, and vulnerability impacts.

## Problem Statement

Modern software development often involves managing hundreds or thousands of transitive dependencies. A simple "Hello World" application can require 847 dependencies, many with critical vulnerabilities that remain unpatched for months. This project provides transparency and predictive analytics for dependency management.

## Features

### NPM Install Time Predictor
- Estimates installation duration based on dependency count and network conditions
- Categorizes wait times: coffee break (< 5 min), lunch break (5-30 min), or vacation (> 30 min)
- Tracks historical installation times for pattern analysis
- Provides recommendations for dependency optimization

### Breaking Change Impact Calculator
- Analyzes semantic versioning patterns across dependencies
- Predicts likelihood of build pipeline failures from version bumps
- Identifies high-risk dependencies with frequent breaking changes
- Calculates impact scores for different upgrade scenarios

## Smart Contracts

### 1. npm-install-time-predictor.clar
Manages installation time predictions and historical data tracking.

**Core Functionality:**
- Register projects with dependency counts
- Record actual installation times
- Calculate predicted durations
- Generate recommendations based on patterns

**Data Structures:**
- Project registry with dependency metadata
- Installation time history
- Prediction models and coefficients

### 2. breaking-change-impact-calculator.clar
Handles breaking change analysis and risk assessment.

**Core Functionality:**
- Track dependency version histories
- Analyze breaking change patterns
- Calculate impact scores
- Generate risk reports for upgrades

**Data Structures:**
- Dependency version registry
- Breaking change incident logs
- Impact scoring matrices
- Risk assessment reports

## Technical Architecture

### Blockchain Platform
Built on the Stacks blockchain using Clarity smart contracts for:
- Immutable audit trails of dependency changes
- Transparent risk scoring algorithms
- Community-driven vulnerability reporting
- Decentralized dependency intelligence

### Data Storage
- On-chain: Critical metadata, scores, and predictions
- Off-chain: Detailed logs and historical analysis data

## Use Cases

1. **Pre-Installation Planning**: Estimate time and resources needed before adding dependencies
2. **Upgrade Risk Assessment**: Evaluate the impact of version bumps before deployment
3. **Dependency Auditing**: Maintain historical records of dependency decisions
4. **Build Pipeline Protection**: Identify risky updates before they break production

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing)
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/busra11954-oss/Dependency-Hell-Navigator.git

# Navigate to project directory
cd Dependency-Hell-Navigator

# Check contracts syntax
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interaction

### Register a Project
```clarity
(contract-call? .npm-install-time-predictor register-project 
  "my-app" 
  u847 
  "node_modules")
```

### Predict Installation Time
```clarity
(contract-call? .npm-install-time-predictor predict-install-time 
  "my-app")
```

### Calculate Breaking Change Impact
```clarity
(contract-call? .breaking-change-impact-calculator analyze-upgrade
  "react"
  "18.2.0"
  "19.0.0")
```

## Development

### Project Structure
```
Dependency-Hell-Navigator/
├── contracts/
│   ├── npm-install-time-predictor.clar
│   └── breaking-change-impact-calculator.clar
├── tests/
│   ├── npm-install-time-predictor.test.ts
│   └── breaking-change-impact-calculator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
```bash
# Run all tests
clarinet test

# Run specific test
clarinet test tests/npm-install-time-predictor.test.ts
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request with detailed description

## License

MIT License - See LICENSE file for details

## Roadmap

- [ ] Integration with npm registry API
- [ ] Machine learning models for prediction accuracy
- [ ] Multi-language support (pip, cargo, maven)
- [ ] Web dashboard for visualization
- [ ] Browser extension for real-time alerts
- [ ] Community vulnerability database

## Support

For questions and support:
- Open an issue on GitHub
- Join our Discord community
- Check the documentation at docs/

## Acknowledgments

Built with Clarity on Stacks blockchain. Thanks to the Stacks and Clarinet teams for excellent developer tools.

---

**Warning**: This tool provides estimates and predictions based on historical data and patterns. Actual results may vary. Always test in development environments before production deployments.
