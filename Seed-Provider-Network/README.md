# Peer-to-Peer Agricultural Seed Trading Platform Contract

## Overview

This smart contract implements a decentralized marketplace that enables direct transactions between farmers and seed suppliers. The platform removes traditional intermediaries, reduces costs, and ensures quality standards through secure escrow services, seller ratings, and transparent dispute resolution mechanisms.

## Key Features

- **Direct Trading**: Farmers can purchase seeds directly from suppliers without intermediaries
- **Escrow Protection**: Funds are held in escrow until delivery confirmation
- **Quality Assurance**: Supplier rating system based on completed transactions and customer reviews
- **Dispute Resolution**: Built-in arbitration system for resolving conflicts
- **Collateral System**: Suppliers must deposit collateral to ensure accountability
- **Transparent Pricing**: Clear commission structure and pricing visibility

## Contract Architecture

### Core Components

**Listing Management**: Suppliers can create, manage, and remove seed product listings with detailed specifications including crop category, seed variety, germination rates, and organic certification status.

**Order Processing**: Complete order lifecycle management from purchase initiation through delivery confirmation, with automatic state transitions and validation at each stage.

**Escrow System**: Secure fund holding mechanism that releases payment to suppliers only after successful delivery confirmation or dispute resolution.

**Reputation System**: Track supplier performance through completed transactions, customer ratings, and calculated trust scores.

**Dispute Resolution**: Formal dispute filing process with administrator arbitration and flexible settlement options.

## Transaction States

Orders progress through the following states:

- **Pending** (0): Initial listing state
- **Confirmed** (1): Order placed and payment escrowed
- **Shipped** (2): Supplier has shipped the order
- **Delivered** (3): Buyer has confirmed receipt
- **Completed** (4): Transaction finalized
- **Disputed** (5): Dispute filed by either party
- **Cancelled** (6): Order or listing cancelled

## Key Functions

### Supplier Functions

**enroll-as-supplier**
- Registers a new supplier with required collateral deposit
- Parameters: collateral-amount (uint)
- Minimum collateral requirement applies

**publish-seed-listing**
- Creates a new seed product listing
- Parameters: crop-category, seed-variety, product-details, unit-price, stock-quantity, germination-percentage, days-to-maturity, organic-certified, listing-duration-blocks
- Requires active supplier registration

**remove-listing**
- Removes an active listing from the marketplace
- Parameters: listing-identifier (uint)
- Only available to listing owner

**record-shipment**
- Updates order status to shipped
- Parameters: order-identifier (uint)
- Only callable by the supplier

**withdraw-collateral**
- Withdraws collateral while maintaining minimum requirement
- Parameters: withdrawal-amount (uint)

### Buyer Functions

**initiate-purchase**
- Creates a new purchase order with escrowed payment
- Parameters: listing-identifier (uint), ordered-quantity (uint), delivery-location (string)
- Validates stock availability and listing expiration

**finalize-delivery**
- Confirms receipt and triggers payment release
- Parameters: order-identifier (uint)
- Releases funds to supplier minus commission

**record-transaction-review**
- Submits feedback and rating for completed transaction
- Parameters: order-identifier (uint), quality-rating (1-5), feedback-text (string)
- Updates supplier reputation metrics

### Dispute Functions

**initiate-dispute**
- Files a formal dispute for an order
- Parameters: order-identifier (uint), dispute-description (string), supporting-evidence (string)
- Available to both buyers and suppliers

**arbitrate-dispute**
- Administrator function to resolve disputes
- Parameters: dispute-identifier (uint), settlement-terms (string), refund-purchaser (bool)
- Handles fund distribution based on resolution

### Administrative Functions

**modify-commission-rate**
- Updates the marketplace commission percentage
- Parameters: updated-rate (uint, basis points)
- Admin only

**adjust-collateral-requirement**
- Changes minimum collateral requirement for suppliers
- Parameters: updated-minimum (uint)
- Admin only

## Read-Only Functions

- **fetch-listing-details**: Retrieve complete listing information
- **fetch-order-details**: Get order status and details
- **fetch-supplier-profile**: View supplier credentials and statistics
- **fetch-review-content**: Access transaction reviews
- **fetch-dispute-details**: View dispute case information
- **fetch-escrow-amount**: Check escrowed funds for an order
- **fetch-supplier-deposit**: View supplier collateral balance
- **fetch-commission-rate**: Get current marketplace commission rate
- **fetch-minimum-collateral**: View minimum collateral requirement
- **compute-transaction-fee**: Calculate commission for a given amount

## Data Structures

### Marketplace Listing
- Supplier address
- Crop category and seed variety
- Product details and specifications
- Pricing and stock information
- Germination percentage
- Days to maturity
- Organic certification status
- Publication and expiration blocks
- Current status

### Transaction Order
- Product listing reference
- Buyer and supplier addresses
- Ordered quantity and payment amount
- Delivery location
- Timestamp blocks for creation, shipment, and receipt
- Transaction state

### Supplier Credentials
- Completed transaction count
- Total reviews and average rating
- Locked collateral amount
- Trust score
- Registration block

### Transaction Feedback
- Quality rating (1-5 scale)
- Written feedback
- Review timestamp

### Dispute Record
- Order reference
- Parties involved
- Dispute description and evidence
- Submission and settlement timestamps
- Settlement terms
- Assigned arbitrator

## Error Codes

- 100: Unauthorized access
- 101: Resource not found
- 102: Insufficient balance
- 103: Permission denied
- 104: Invalid amount
- 105: Duplicate entry
- 106: Invalid state
- 107: Listing expired
- 108: Invalid rating value
- 109: Review already submitted
- 110: Dispute already filed
- 111: Invalid resolution
- 112: Validation failed

## Platform Parameters

**Commission Rate**: Default 2.5% (250 basis points out of 10,000)

**Minimum Collateral**: Default 1,000,000 microSTX

These parameters can be adjusted by the contract administrator to adapt to market conditions.

## Security Features

- Input validation on all user-provided data
- State machine enforcement for order progression
- Collateral requirements for supplier accountability
- Escrow protection for buyer funds
- Multi-party permission checks
- Expiration mechanisms for listings

## Usage Guidelines

### For Suppliers

1. Register by depositing the minimum required collateral
2. Create detailed listings with accurate product information
3. Update order status to 'shipped' when products are dispatched
4. Maintain high-quality service to build reputation
5. Ensure sufficient collateral remains locked

### For Buyers

1. Review supplier ratings and credentials before purchasing
2. Verify listing details including germination rates and certifications
3. Confirm delivery to trigger payment release
4. Submit honest reviews to help the community
5. File disputes only when necessary with supporting evidence

### For Administrators

1. Monitor platform activity and health metrics
2. Resolve disputes fairly based on evidence
3. Adjust commission rates to maintain platform sustainability
4. Update collateral requirements as needed
5. Ensure system integrity and user protection