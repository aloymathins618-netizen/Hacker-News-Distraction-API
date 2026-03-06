# Hacker-News-Distraction-API

**Ensures you read 200 opinions before writing 20 lines of code.**

## Overview

The Hacker-News-Distraction-API is a smart contract system built on Stacks blockchain using Clarity. This project humorously captures the modern developer's dilemma: the constant battle between productivity and the irresistible pull of tech news, discussions, and debates.

## Concept

This system provides two core services:

1. **Orange Website Interrupt Service** - Serves controversy precisely when you start focusing
2. **Comment Thread Time Sink** - Calculates hours wasted arguing about programming languages

## Architecture

The project consists of two independent smart contracts:

### Contract 1: `orange-website-interrupt-service`
Manages interruption events that trigger when developers attempt to focus on productive work. Tracks distraction metrics, controversy levels, and user engagement patterns.

**Key Features:**
- Interrupt event creation and tracking
- Controversy scoring system
- User focus session monitoring
- Distraction statistics aggregation

### Contract 2: `comment-thread-time-sink`
Analyzes and quantifies time spent in comment thread debates, particularly those involving programming language preferences and framework choices.

**Key Features:**
- Thread debate tracking
- Time waste calculation algorithms
- Language debate categorization
- User participation metrics

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Vitest with Clarinet SDK

## Project Structure

```
Hacker-News-Distraction-API/
├── contracts/
│   ├── orange-website-interrupt-service.clar
│   └── comment-thread-time-sink.clar
├── tests/
│   ├── orange-website-interrupt-service.test.ts
│   └── comment-thread-time-sink.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/aloymathins618-netizen/Hacker-News-Distraction-API.git
cd Hacker-News-Distraction-API
```

2. Install dependencies:
```bash
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
npm test
```

Start local development environment:
```bash
clarinet integrate
```

## Contract Deployment

Contracts can be deployed to Devnet, Testnet, or Mainnet using Clarinet:

```bash
clarinet deployments apply -p <deployment-plan>
```

## Usage Examples

### Triggering an Interrupt Event

```clarity
(contract-call? .orange-website-interrupt-service trigger-interruption u100)
```

### Calculating Time Wasted

```clarity
(contract-call? .comment-thread-time-sink calculate-wasted-time u42)
```

## Smart Contract Specifications

Both contracts implement read-only functions for data queries and public functions for state modifications. All state changes are atomic and follow Clarity's security best practices.

### Security Considerations

- No cross-contract calls to minimize attack surface
- Input validation on all public functions
- Proper access control mechanisms
- Safe arithmetic operations with overflow protection

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - feel free to use this project as a learning resource or foundation for your own Clarity smart contracts.

## Acknowledgments

Inspired by the universal developer experience of getting sidetracked by tech news and endless comment threads when attempting to be productive.

## Contact

For questions or suggestions, please open an issue on GitHub.

---

*"The best code is the code you write after reading 200 Hacker News comments about why you shouldn't write it."*
