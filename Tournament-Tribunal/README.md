# Professional Esports Guild

A decentralized autonomous organization built on the Stacks blockchain for managing competitive gaming teams, handling player rosters, tournament sponsorships, prize distribution, and gaming equipment pooling.

## Overview

The Professional Esports Guild enables a community of competitive gamers to collectively fund tournament participation, manage prize distributions transparently, and make democratic decisions through blockchain-based governance. The smart contract handles player recruitment, tournament lifecycle management, sponsorship tracking, and equitable prize distribution.

## Features

### Player Roster Management
- Recruit new players with assigned reputation scores
- Track cumulative sponsorship contributions
- Maintain active/inactive player status
- Prevent duplicate registrations
- Enforce minimum roster thresholds
- Maximum individual reputation share cap (40%)

### Tournament Management System
- Register tournaments with sponsorship goals
- Multi-phase lifecycle: FUNDING, ACTIVE
- Track sponsorships from multiple players
- Record and distribute prize winnings
- Set tournament deadlines and duration limits
- Automated status transitions upon full funding
- Team captain leadership roles

### Prize Distribution
- Log tournament winnings as they occur
- Calculate proportional shares based on sponsorships
- Track distribution history per tournament
- Prevent duplicate distributions
- Transparent prize accounting ledger

### Democratic Governance
- Create polls for guild management
- Reputation-weighted voting system
- Multiple poll categories supported:
  - ADD_MEMBER: Recruit new players
  - REMOVE_MEMBER: Remove player access
  - FUND_ALLOCATION: Allocate treasury resources
  - POLICY_CHANGE: Modify guild policies
  - OTHER: General proposals
- Time-bound voting windows (1008 blocks)
- Prevent duplicate votes

## Contract Constants

```clarity
minimum-player-roster: 3
maximum-reputation-cap: 40%
poll-duration-blocks: 1008 blocks
maximum-tournament-duration: 52560 blocks
```

## Core Functions

### Public Functions

**Player Operations**
- `recruit-new-player(player-address, initial-reputation)` - Register a new player
- `remove-player-from-roster(target-player)` - Deactivate a player (commander only)

**Tournament Operations**
- `register-tournament(name, details, goal, prizes, duration)` - Create new tournament
- `sponsor-tournament(tournament-id, sponsorship-amount)` - Sponsor a tournament
- `log-tournament-winnings(tournament-id, prize-amount)` - Record prize earnings
- `distribute-tournament-prizes(tournament-id)` - Distribute prizes to sponsors

**Governance Operations**
- `create-guild-poll(question, info, category, target, budget)` - Create poll
- `submit-poll-vote(poll-id, vote-approve)` - Vote on polls

### Read-Only Functions

- `get-player-profile(player-address)` - Get player details
- `get-tournament-info(tournament-id)` - Get tournament information
- `get-tournament-prize-summary(tournament-id)` - Get prize metrics
- `get-player-sponsorship-details(tournament-id, player)` - Get sponsorship data
- `get-poll-details(poll-id)` - Get governance poll details
- `get-guild-statistics()` - Get overall guild statistics
- `verify-player-voting-status(player-address)` - Check voting eligibility
- `calculate-player-prize-share(tournament-id, player)` - Calculate prize percentage
- `calculate-total-poll-votes(poll-id)` - Get total votes for poll

## Data Structures

### Maps
- `esports-player-roster` - Player profiles and reputation scores
- `tournament-competition-registry` - Tournament details and status
- `tournament-prize-ledger` - Prize tracking and distribution
- `player-tournament-sponsorships` - Individual player sponsorships
- `guild-governance-polls` - Governance proposals
- `player-poll-participation` - Voting participation records

### Variables
- `next-tournament-id` - Auto-incrementing tournament ID
- `next-poll-id` - Auto-incrementing poll ID
- `total-active-players` - Number of active players
- `total-reputation-points` - Total reputation points in circulation
- `guild-treasury-balance` - Available treasury balance

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u1 | ERR-UNAUTHORIZED-OPERATION | Unauthorized action |
| u2 | ERR-PLAYER-NOT-REGISTERED | Player not registered |
| u3 | ERR-PLAYER-ALREADY-EXISTS | Player already exists |
| u4 | ERR-INSUFFICIENT-TREASURY | Not enough treasury funds |
| u5 | ERR-INVALID-VALUE | Invalid amount provided |
| u6 | ERR-TOURNAMENT-NOT-FOUND | Tournament doesn't exist |
| u7 | ERR-TOURNAMENT-ALREADY-REGISTERED | Tournament already exists |
| u8 | ERR-TOURNAMENT-NOT-LIVE | Wrong tournament status |
| u9 | ERR-INVALID-REPUTATION-SCORE | Reputation share exceeds limit |
| u10 | ERR-PRIZE-CLAIM-UNAVAILABLE | Cannot claim prize |
| u11 | ERR-POLL-EXPIRED | Voting period ended |
| u12 | ERR-ALREADY-PARTICIPATED | Already voted |
| u13 | ERR-MINIMUM-ROSTER-SIZE | Below minimum threshold |
| u14 | ERR-INVALID-INPUT_DATA | Parameter validation failed |
| u15 | ERR-TEXT-LENGTH-VIOLATION | String length invalid |

## Security Features

- Commander-only administrative functions
- Permission checks on all state-changing operations
- Overflow/underflow protection on arithmetic operations
- Maximum reputation share enforcement (40% cap)
- Minimum player threshold (3 players minimum)
- String length validation
- Duplicate prevention mechanisms
- Status verification before operations
- Sponsorship amount validation

## Validation Rules

**String Lengths**
- Tournament names: 1-50 characters
- Tournament details: 1-200 characters
- Poll questions: 1-100 characters
- Poll detailed info: 1-300 characters

**Numeric Constraints**
- Tournament duration: 1 to 52,560 blocks
- Reputation points: Must be positive
- Sponsorship amounts: Must be positive
- Maximum individual reputation share: 40%
- Prize amounts: Must be positive

## Usage Examples

### Recruit a Player
```clarity
(contract-call? .esports-guild recruit-new-player 'ST1PLAYER 100)
```

### Register a Tournament
```clarity
(contract-call? .esports-guild register-tournament 
  "League Championship Finals" 
  "Professional League of Legends tournament with international teams competing for glory" 
  u50000 
  u100000 
  u15000)
```

### Sponsor a Tournament
```clarity
(contract-call? .esports-guild sponsor-tournament u1 u25000)
```

### Log Tournament Winnings
```clarity
(contract-call? .esports-guild log-tournament-winnings u1 u75000)
```

### Distribute Prizes
```clarity
(contract-call? .esports-guild distribute-tournament-prizes u1)
```

### Create a Governance Poll
```clarity
(contract-call? .esports-guild create-guild-poll 
  "Recruit New Mid Laner" 
  "Proposal to recruit ProGamer123 who has won multiple regional championships and brings strong shotcalling skills" 
  "ADD_MEMBER" 
  (some 'ST1NEWPLAYER) 
  none)
```

### Vote on a Poll
```clarity
(contract-call? .esports-guild submit-poll-vote u1 true)
```

### Calculate Prize Share
```clarity
(contract-call? .esports-guild calculate-player-prize-share u1 'ST1PLAYER)
```

## Workflow Example

1. **Player Recruitment**: Commander recruits players with initial reputation scores
2. **Tournament Registration**: A player registers an upcoming tournament with sponsorship needs
3. **Funding Phase**: Multiple players sponsor the tournament to fund participation
4. **Competition**: Once fully funded, tournament status changes to ACTIVE
5. **Prize Recording**: Team captain logs prize winnings as they are earned
6. **Distribution**: Team captain distributes prizes proportionally to sponsors
7. **Governance**: Players propose and vote on guild decisions

## Reputation and Prize Calculation

### Reputation Percentage
```
player_reputation_percentage = (player_reputation / total_reputation) * 100
```

### Prize Share
```
player_prize_share = (player_sponsorship / total_tournament_sponsorship) * 100
```

Players receive prizes proportional to their sponsorship contribution for each specific tournament, independent of their overall reputation score in the guild.

## Architecture Notes

### Separation of Concerns
- Player reputation scores determine voting power in governance
- Tournament sponsorships determine prize distribution per tournament
- These two systems operate independently but complement each other

### Treasury Management
The guild treasury tracks all funds flowing through the system, including tournament sponsorships and prize winnings.

### Team Captain Role
Each tournament has a designated team captain (the player who registered it) who has authority to:
- Log tournament winnings
- Distribute prizes to sponsors

## Development

### Prerequisites
- Clarity CLI
- Stacks blockchain node
- Clarinet (for testing)

### Testing
Run comprehensive tests to verify:
- Player recruitment and removal flows
- Tournament lifecycle (registration, funding, prize distribution)
- Sponsorship tracking accuracy
- Prize calculation correctness
- Governance poll creation and voting
- Edge cases and error handling
- Treasury balance management
- Status transitions
- Multi-player sponsorship scenarios

### Deployment
Deploy to Stacks mainnet or testnet using Clarinet or Hiro Wallet.

## Use Cases

### Tournament Sponsorship
Players pool resources to fund tournament entry fees, travel costs, and equipment upgrades. Prizes are distributed proportionally to contributors.

### Prize Pool Management
Transparent tracking of tournament winnings ensures fair distribution based on sponsorship contributions.

### Democratic Decision Making
Players vote on important guild decisions such as recruiting new members, allocating funds for equipment, or changing guild policies.

### Reputation System
Players build reputation through contributions and participation, which translates to greater voting power in governance decisions.