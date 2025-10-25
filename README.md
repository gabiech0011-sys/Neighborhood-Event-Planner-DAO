# 🏘️ Neighborhood Event Planner DAO

A decentralized autonomous organization (DAO) smart contract for organizing and managing neighborhood events on the Stacks blockchain. Community members can propose events, vote on proposals, and collectively manage event funding.

## 🌟 Features

### 👥 DAO Membership
- **Join the DAO**: Anyone can become a member and participate in community decisions
- **Reputation System**: Build reputation through event participation and organization
- **Weighted Voting**: Voting power increases with reputation (1 + reputation/10)

### 📅 Event Management  
- **Create Events**: DAO members can organize neighborhood events with customizable details
- **Event Registration**: Members can register for events with optional ticket payments
- **Capacity Management**: Set maximum attendee limits for proper planning
- **Status Tracking**: Monitor event status from creation to completion

### 🗳️ Governance System
- **Proposal Creation**: Submit funding proposals with required deposits
- **Democratic Voting**: Members vote on proposals with weighted voting power  
- **Automatic Execution**: Successful proposals execute automatically after voting period
- **Minimum Participation**: Requires 50% member participation for proposal validity

### 💰 Treasury Management
- **Event Funding**: Collect ticket payments and manage event finances
- **Proposal Funding**: Distribute funds based on successful governance votes
- **Deposit System**: Proposal deposits ensure serious participation

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for interaction

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Neighborhood-Event-Planner-DAO
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

## 📖 Usage Guide

### Joining the DAO
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO join-dao)
```

### Creating an Event
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO create-event 
    "Community BBQ" 
    "Annual neighborhood barbecue in Central Park" 
    "Central Park Pavilion" 
    u1440        ;; Start in 1440 blocks (~10 days)
    u50          ;; Max 50 attendees  
    u1000000)    ;; 1 STX ticket price
```

### Registering for an Event
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO register-for-event u1)
```

### Creating a Funding Proposal
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO create-proposal
    "Park Cleanup Supplies"
    "Request funding for cleaning supplies for monthly park cleanup"
    u5000000     ;; 5 STX requested
    'SP1ABCD...) ;; Recipient address
```

### Voting on Proposals
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO vote-on-proposal u1 true) ;; Vote yes
(contract-call? .Neighborhood-Event-Planner-DAO vote-on-proposal u1 false) ;; Vote no  
```

### Executing Proposals
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO execute-proposal u1)
```

## 🔍 Read-Only Functions

### Check Event Details
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO get-event u1)
```

### View Member Information  
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO get-member-info 'SP1ABCD...)
```

### Get DAO Statistics
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO get-dao-stats)
```

### Check Proposal Results
```clarity
(contract-call? .Neighborhood-Event-Planner-DAO calculate-proposal-result u1)
```

## ⚙️ Configuration

### Key Constants
- **MIN-PROPOSAL-DEPOSIT**: 1 STX deposit required for proposals
- **VOTING-PERIOD**: 1440 blocks (~10 days) for proposal voting
- **MIN-PARTICIPATION**: 50% member participation required  
- **EVENT-DURATION**: 2880 blocks (~20 days) default event duration

## 🏗️ Architecture

### Data Structures
- **Events**: Store event details, attendance, and financial information
- **Members**: Track member reputation, participation, and activity status  
- **Proposals**: Manage governance proposals with voting mechanics
- **EventAttendees**: Link members to events with payment tracking
- **EventFunds**: Track financial flows for each event

### Error Codes
- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists  
- `u103`: Insufficient funds
- `u104-u111`: Various operational constraints

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## 📜 License

This project is open source and available under the MIT License.

## 🔗 Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

*Built with ❤️ for neighborhood communities on Stacks*
