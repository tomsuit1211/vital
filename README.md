# Vital - Gamified Wellness Rewards System

## Overview

Vital is a blockchain-based wellness rewards system built on the Stacks blockchain using Clarity smart contracts. The platform gamifies health habit tracking by rewarding users with points and achievements for maintaining healthy behaviors, creating an engaging and motivating wellness ecosystem.

## Features

### 🎯 Core Functionality
- **Habit Tracking**: Track daily wellness activities and build consistent routines
- **Point System**: Earn Vital Points (VP) for completing health activities
- **Achievement System**: Unlock badges and milestones for reaching wellness goals
- **Streak Management**: Build and maintain activity streaks for bonus rewards
- **Challenge Participation**: Join wellness challenges with community rewards

### 🏆 Gamification Elements
- Progressive point multipliers for consistent activity
- Achievement badges for various wellness milestones
- Leaderboards and community challenges
- Streak bonuses and consistency rewards
- Special rewards for long-term commitment

## System Architecture

The Vital system consists of two main smart contracts:

### 1. Wellness Tracker Contract (`wellness-tracker.clar`)
- Manages user profiles and activity tracking
- Records daily wellness activities and progress
- Calculates points and streak management
- Handles achievement unlocking logic

### 2. Rewards Manager Contract (`rewards-manager.clar`)
- Manages the point system and reward distribution
- Tracks user balances and transaction history
- Handles challenge creation and participation
- Manages achievement badges and milestones

## Smart Contract Features

### Data Structures
- **User Profiles**: Personal wellness data and preferences
- **Activities**: Daily activity records and completion status
- **Achievements**: Badge system with various wellness milestones
- **Challenges**: Community challenges with participation tracking
- **Rewards**: Point balances and reward distribution records

### Key Functions
- `register-user`: Create new user profile in the wellness system
- `log-activity`: Record completion of wellness activities
- `calculate-points`: Compute points based on activity and consistency
- `award-achievement`: Unlock achievement badges for milestones
- `create-challenge`: Launch community wellness challenges
- `distribute-rewards`: Award points and bonuses to participants

## Wellness Activities

### Supported Activity Types
- **Physical Exercise**: Steps, workouts, sports activities
- **Nutrition**: Healthy meal logging, water intake tracking
- **Mental Health**: Meditation, mindfulness, stress management
- **Sleep**: Sleep quality and duration tracking
- **Social Wellness**: Community engagement and support

### Point System
- Base points for activity completion (10-50 VP per activity)
- Streak multipliers (1.1x to 2.0x for consecutive days)
- Achievement bonuses (50-500 VP for milestones)
- Challenge rewards (100-1000 VP for participation)

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- Node.js (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/[username]/vital.git
cd vital
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### For Users
1. Register your wellness profile
2. Set your daily activity goals
3. Log completed wellness activities
4. Earn points and unlock achievements
5. Participate in community challenges
6. Track your wellness progress over time

### Activity Logging
1. Complete your wellness activity
2. Use the platform to log your activity
3. Receive immediate point rewards
4. Build streaks for bonus multipliers
5. Work towards achievement milestones

## Development

### Project Structure
```
vital/
├── contracts/              # Clarity smart contracts
│   ├── wellness-tracker.clar
│   └── rewards-manager.clar
├── tests/                 # Contract tests
├── settings/              # Network configurations
├── Clarinet.toml          # Project configuration
├── package.json           # Node.js dependencies
└── README.md              # This file
```

### Running Tests
```bash
# Check contract syntax
clarinet check

# Run all tests
npm test

# Run specific test
clarinet test tests/wellness-tracker_test.ts
```

### Deployment
1. Configure network settings in `settings/`
2. Deploy contracts using Clarinet
3. Verify deployment on Stacks Explorer

## Gamification Mechanics

### Achievement System
- **Beginner Badges**: First activity, first week complete
- **Consistency Awards**: 30-day streak, 100-day streak
- **Activity Mastery**: Expert level in specific activity types
- **Community Leader**: Top performer in challenges

### Challenge Types
- **Daily Challenges**: Simple activities with quick rewards
- **Weekly Goals**: Multi-day consistency challenges
- **Monthly Themes**: Focus on specific wellness areas
- **Community Events**: Group challenges with shared rewards

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run tests and ensure they pass
6. Submit a pull request

## Security Considerations

- All user data is stored on-chain for transparency
- Point calculations are deterministic and verifiable
- Achievement unlocking follows strict criteria
- Challenge participation is tamper-proof

## Roadmap

- [ ] Mobile app integration for easy activity logging
- [ ] Wearable device integration (fitness trackers, smartwatches)
- [ ] Social features and friend networks
- [ ] Marketplace for redeeming points
- [ ] Partnership with health organizations

## License

This project is open source and available under the [MIT License](LICENSE).

## Support

For questions, issues, or contributions:
- Create an issue on GitHub
- Contact the development team
- Check documentation and examples

---

**Built with ❤️ for better health and wellness through gamification**
