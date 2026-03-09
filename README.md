WedDAO is a decentralized autonomous organization (DAO) designed for collective wedding gift pooling. It allows friends, family, and loved ones to pool their contributions for wedding gifts, vote on how funds should be used, and ensure transparent and democratic management of wedding gift funds.

## Features

### Core Functionality
- **Gift Pooling**: Contributors can add STX tokens to wedding gift pools
- **Democratic Voting**: Contributors can vote on gift proposals and fund disbursement
- **Couple Management**: Wedding couples can create and manage their gift pools
- **Proposal System**: Anyone can propose how pooled funds should be used
- **Transparent Tracking**: All contributions and disbursements are recorded on-chain

### Smart Contract Features
- **Pool Creation**: Couples can create new wedding gift pools
- **Contribution Tracking**: All contributions are tracked with contributor addresses and amounts
- **Voting Mechanism**: Weighted voting based on contribution amounts
- **Fund Management**: Secure holding and disbursement of pooled funds
- **Proposal Management**: Create, vote on, and execute funding proposals

## How It Works

1. **Pool Creation**: A wedding couple creates a new gift pool with their details
2. **Contributions**: Friends and family contribute STX tokens to the pool
3. **Proposals**: Contributors or couples can propose how to use the funds
4. **Voting**: Contributors vote on proposals, with voting power proportional to contributions
5. **Execution**: Approved proposals are executed, disbursing funds as voted

## Technical Details

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token**: STX (native Stacks token)
- **Minimum Contribution**: 1 STX
- **Voting Threshold**: 60% approval required for proposal execution

## Contract Functions

### Public Functions
- `create-pool`: Create a new wedding gift pool
- `contribute-to-pool`: Add STX tokens to an existing pool
- `create-proposal`: Propose how to use pooled funds
- `vote-on-proposal`: Vote for or against a proposal
- `execute-proposal`: Execute an approved proposal
- `withdraw-contribution`: Withdraw contribution (if allowed)

### Read-Only Functions
- `get-pool-info`: Get details about a specific pool
- `get-contribution-info`: Get contributor's contribution details
- `get-proposal-info`: Get details about a specific proposal
- `get-pool-balance`: Get current balance of a pool
- `get-voting-power`: Get voting power of a contributor

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation
```bash
git clone <repository-url>
cd WedDAO
clarinet console
```

### Testing
```bash
clarinet check
clarinet test
```

## Usage Examples

### Creating a Pool
```clarity
(contract-call? .wedding-gift-dao create-pool 
  "John & Jane's Wedding" 
  "Help us start our new life together!")
```

### Contributing to a Pool
```clarity
(contract-call? .wedding-gift-dao contribute-to-pool u1 u1000000)
```

### Creating a Proposal
```clarity
(contract-call? .wedding-gift-dao create-proposal 
  u1 
  "Kitchen appliances" 
  u500000)
```

## Security Considerations

- All funds are held securely in the smart contract
- Voting is weighted by contribution amount to prevent spam
- Proposals require majority approval before execution
- Contributors can withdraw funds only under specific conditions
- All transactions are transparent and verifiable on-chain

## Contributing

We welcome contributions to improve WedDAO! Please feel free to submit issues and enhancement requests.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support, please create an issue in the repository or contact the development team.

---

**WedDAO - Making wedding gifts more meaningful through collective decision-making**