
SubAI is a revolutionary blockchain-based platform that enables decentralized AI model hosting and pay-per-inference usage. Built on the Stacks blockchain using Clarity smart contracts, SubAI provides a transparent, secure, and fair ecosystem for AI model providers and users.

## 🌟 Features

### For AI Model Providers
- **Decentralized Model Hosting**: Register and monetize your AI models on-chain
- **Transparent Revenue Tracking**: Real-time earnings and inference statistics
- **Dynamic Pricing Control**: Update model pricing anytime
- **Model Management**: Activate/deactivate models as needed
- **Direct Payments**: Receive payments directly to your wallet (minus platform fee)

### For AI Users
- **Pay-per-Inference**: Only pay for what you use
- **Tiered Subscriptions**: Basic, Premium, and Enterprise tiers with benefits
- **Account Balance System**: Deposit funds and manage your usage
- **Usage Tracking**: Monitor your monthly inference consumption
- **Cost Transparency**: See exact pricing before running inference

### Platform Features
- **Three Subscription Tiers**: Basic (100/month), Premium (1000/month), Enterprise (10000/month)
- **Automatic Discounts**: Premium users get 10% off, Enterprise get 20% off
- **Monthly Usage Limits**: Prevent overspending with tier-based limits
- **Comprehensive Logging**: Full audit trail of all inferences
- **Platform Revenue Model**: 2% platform fee on all transactions

## 🏗️ Architecture

### Smart Contract Structure

```
SubAI Platform Contract
├── User Management
│   ├── User Registration
│   ├── Subscription Management  
│   ├── Fund Deposits/Withdrawals
│   └── Profile Management
├── Model Management
│   ├── Model Registration
│   ├── Price Updates
│   ├── Status Management
│   └── Revenue Tracking
├── Inference Engine
│   ├── Pay-per-inference Processing
│   ├── Discount Calculations
│   ├── Usage Tracking
│   └── Payment Distribution
└── Platform Administration
    ├── Contract Pause/Resume
    ├── Revenue Withdrawal
    └── Platform Statistics
```

### Data Models

#### User Profile
- Subscription tier and expiry
- Account balance and spending history
- Total inferences and join date

#### AI Model
- Owner, name, and description
- Model type (Text, Image, Audio, Video)
- Pricing and revenue statistics
- Active status and creation date

#### Inference Log
- User, model, and cost information
- Timestamp and input hash
- Complete audit trail

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd subai
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Run tests**
   ```bash
   clarinet check
   npm test
   ```

### Usage Examples

#### For Users

1. **Register as a user**
   ```clarity
   (contract-call? .subai-platform register-user)
   ```

2. **Deposit funds**
   ```clarity
   (contract-call? .subai-platform deposit-funds u1000000) ;; 1 STX
   ```

3. **Upgrade subscription**
   ```clarity
   (contract-call? .subai-platform upgrade-subscription u2 u1) ;; Premium for 1 month
   ```

4. **Run inference**
   ```clarity
   (contract-call? .subai-platform run-inference u1 0x1234567890abcdef...)
   ```

#### For Model Providers

1. **Register a model**
   ```clarity
   (contract-call? .subai-platform register-model 
     "GPT-Style Text Generator" 
     "Advanced language model for text generation"
     u1  ;; Text model
     u50000  ;; 0.05 STX per inference
   )
   ```

2. **Update model pricing**
   ```clarity
   (contract-call? .subai-platform update-model-price u1 u75000) ;; 0.075 STX
   ```

3. **Toggle model status**
   ```clarity
   (contract-call? .subai-platform toggle-model-status u1)
   ```

## 💳 Subscription Tiers

| Tier | Monthly Cost | Monthly Inferences | Discount | Priority Access |
|------|-------------|-------------------|-----------|----------------|
| **Basic** | 1 STX | 100 | 0% | No |
| **Premium** | 5 STX | 1,000 | 10% | Yes |
| **Enterprise** | 20 STX | 10,000 | 20% | Yes |

## 🔧 API Reference

### Public Functions

#### User Management
- `register-user()` - Register new user with Basic tier
- `upgrade-subscription(tier, months)` - Upgrade to higher tier
- `deposit-funds(amount)` - Add STX to account balance
- `withdraw-funds(amount)` - Withdraw STX from account

#### Model Management  
- `register-model(name, description, type, price)` - Register new AI model
- `update-model-price(model-id, price)` - Update model pricing
- `toggle-model-status(model-id)` - Activate/deactivate model

#### Inference Engine
- `run-inference(model-id, input-hash)` - Execute inference and pay

#### Administrative
- `pause-contract()` - Emergency pause (owner only)
- `resume-contract()` - Resume operations (owner only)
- `withdraw-platform-revenue(amount)` - Withdraw platform fees (owner only)

### Read-Only Functions
- `get-model-info(model-id)` - Get model details
- `get-user-profile(user)` - Get user profile
- `get-platform-stats()` - Get platform statistics
- `get-subscription-cost(tier, months)` - Calculate subscription cost
- `calculate-inference-cost(model-id, user)` - Preview inference cost

## 🧪 Testing

Run the test suite to ensure everything works correctly:

```bash
# Check contract syntax
clarinet check

# Run unit tests
npm test

# Run integration tests
clarinet test
```

## 📊 Platform Statistics

The platform tracks comprehensive metrics:
- Total models registered
- Total users registered  
- Total inferences processed
- Platform revenue earned
- Contract pause status

## 🔒 Security Features

- **Owner-only administrative functions**
- **Input validation on all parameters**
- **Balance checks before operations**
- **Subscription expiry enforcement**
- **Monthly usage limits**
- **Emergency pause capability**

## 🛠️ Development

### Project Structure
```
subai/
├── contracts/
│   └── subai-platform.clar     # Main smart contract
├── tests/
│   └── subai-platform.test.ts  # Test suite
├── settings/
│   ├── Devnet.toml            # Development settings
│   ├── Testnet.toml           # Testnet settings
│   └── Mainnet.toml           # Mainnet settings
├── Clarinet.toml              # Project configuration
├── package.json               # Dependencies
└── README.md                  # Documentation
```

### Key Design Decisions

1. **Subscription Model**: Three-tier system balances accessibility and revenue
2. **Pay-per-inference**: Users only pay for actual usage
3. **Platform Fee**: 2% fee ensures sustainable platform development
4. **Monthly Limits**: Prevents accidental overspending
5. **Direct Payments**: Model owners receive payments directly

## 🚀 Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## 📈 Roadmap

- **Phase 1**: Core platform functionality ✅
- **Phase 2**: Advanced model types and pricing models
- **Phase 3**: Governance token integration
- **Phase 4**: Cross-chain compatibility
- **Phase 5**: Decentralized model storage

## 🤝 Contributing

We welcome contributions! Please read our contributing guidelines and submit pull requests for any improvements.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

- Built on Stacks blockchain
- Powered by Clarity smart contracts
- Inspired by the decentralized AI movement

---

**SubAI Platform** - Democratizing AI through blockchain technology 🚀