 TourTreasury  Decentralized Concert Tour Funding Platform

A Stacks smart contract enabling decentralized, crowdfunded concert tours where fans prepurchase tickets and artists receive upfront capital with guaranteed audience commitment.

 Overview

TourTreasury revolutionizes tour financing by allowing artists to secure funding directly from fans through transparent, blockchainbased ticket presales. Fans gain guaranteed access to shows while artists receive upfront capital without traditional intermediaries.

 How It Works

 For Artists
1. Create a tour campaign specifying funding target, ticket price, and deadline
2. Activate the campaign to begin accepting purchases
3. Once funding target is reached, withdraw accumulated funds
4. Mark campaign as complete upon tour delivery

 For Fans
1. Browse active tour campaigns
2. Purchase tickets at lockedin prices using STX
3. Secure guaranteed access to the concert
4. Receive campaign updates and completion status

 Smart Contract Features

 Core Functionality
 Campaign Creation: Artists initialize campaigns with targets, deadlines, and ticket pricing
 Dynamic State Management: Campaigns autotransition through states (Pending → Active → Funded → Completed)
 STX Settlement: Direct blockchain payment settlement with transparent fee structure
 Balance Tracking: Percampaign fund accumulation and withdrawal management
 Purchase History: Onchain record of all fan purchases and ticket allocations

 Access Control
 Artistonly operations: Create campaign, activate, claim funds, complete campaign
 Fanaccessible: Purchase tickets, check purchase history, view campaign status
 Public functions: Query campaign details, funding progress, and engagement metrics

 Error Handling
 Campaign validation (nonexistent, inactive, expired)
 Amount validation (positive values, sufficient balances)
 Authorization checks (artist verification)
 State validation (campaign lifecycle enforcement)


 Campaign State Lifecycle

 State  Description  Transitions To 

 PENDING  Campaign created, awaiting activation  ACTIVE 
 ACTIVE  Accepting ticket purchases  FUNDED or COMPLETED 
 FUNDED  Target reached, awaiting withdrawal  COMPLETED 
 COMPLETED  Campaign finished, funds claimed  N/A 

 Data Structures

 Campaign
 artist: principal
 tourname: string (256 chars)
 targetfunds: uint
 fundingdeadline: uint (block height)
 state: uint (03)
 totalraised: uint
 ticketprice: uint
 maxtickets: uint
 ticketssold: uint
 createdat: uint

 Fan Purchase
 campaignid: uint
 fan: principal
 tickets: uint
 amountpaid: uint

 Campaign Balance
 campaignid: uint
 balance: uint

 Testing

Run Clarinet validation:
bash
clarinet check

All tests pass without errors or warnings.

 Security Considerations

 Artistonly operations protected by principal verification
 STX transfers atomic (allornothing execution)
 Campaign state immutability (sequential progression only)
 Balance accuracy (tracked percampaign)
 Deadline enforcement (purchase window closure)


 Deployment

1. Install Clarinet: [https://docs.stacks.co/clarinet](https://docs.stacks.co/clarinet)
2. Clone repository and navigate to project
3. Run: `clarinet check` (validation)
4. Deploy: `clarinet deployments apply` (production)


 Future Enhancements

 Partial refunds for failed campaigns
 Resale/secondary market for tickets
 Multiartist collaborative tours
 Governance token rewards
 Integration with ticket verification systems


 License

MIT

 Support

For issues, questions, or contributions: [GitHub Issues]