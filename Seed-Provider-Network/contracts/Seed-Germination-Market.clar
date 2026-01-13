;; Peer-to-Peer Agricultural Seed Trading Platform Smart Contract
;; This smart contract enables direct transactions between farmers and seed suppliers
;; through a decentralized marketplace. It provides secure escrow services, quality
;; verification through seller ratings, transparent dispute resolution, and removes
;; traditional intermediaries to reduce costs for farmers while ensuring quality standards.

(define-constant contract-administrator tx-sender)

;; Error codes for transaction validation and processing
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-PERMISSION-DENIED (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-DUPLICATE-ENTRY (err u105))
(define-constant ERR-INVALID-STATE (err u106))
(define-constant ERR-LISTING-EXPIRED (err u107))
(define-constant ERR-INVALID-RATING-VALUE (err u108))
(define-constant ERR-REVIEW-ALREADY-SUBMITTED (err u109))
(define-constant ERR-DISPUTE-ALREADY-FILED (err u110))
(define-constant ERR-INVALID-RESOLUTION (err u111))
(define-constant ERR-VALIDATION-FAILED (err u112))

;; Transaction lifecycle states
(define-constant order-state-pending u0)
(define-constant order-state-confirmed u1)
(define-constant order-state-shipped u2)
(define-constant order-state-delivered u3)
(define-constant order-state-completed u4)
(define-constant order-state-disputed u5)
(define-constant order-state-cancelled u6)

;; Platform operational parameters
(define-data-var next-available-listing-identifier uint u1)
(define-data-var next-available-order-identifier uint u1)
(define-data-var next-available-dispute-identifier uint u1)
(define-data-var marketplace-commission-rate uint u250)
(define-data-var required-seller-collateral-minimum uint u1000000)

;; Storage for seed product listings
(define-map marketplace-listings
    { listing-identifier: uint }
    {
        supplier-address: principal,
        crop-category: (string-ascii 50),
        seed-variety: (string-ascii 50),
        product-details: (string-ascii 500),
        unit-price: uint,
        stock-quantity: uint,
        germination-percentage: uint,
        days-to-maturity: uint,
        organic-certified: bool,
        publication-block: uint,
        expiration-block: uint,
        current-status: uint
    }
)

;; Storage for buyer purchase transactions
(define-map transaction-orders
    { order-identifier: uint }
    {
        product-listing-id: uint,
        purchaser-address: principal,
        supplier-address: principal,
        ordered-quantity: uint,
        payment-amount: uint,
        delivery-location: (string-ascii 200),
        order-creation-block: uint,
        shipment-block: (optional uint),
        reception-block: (optional uint),
        transaction-state: uint
    }
)

;; Storage for supplier reputation data
(define-map supplier-credentials
    { supplier-address: principal }
    {
        completed-transactions: uint,
        total-reviews: uint,
        rating-average: uint,
        locked-collateral: uint,
        trust-score: uint,
        registration-block: uint
    }
)

;; Storage for customer feedback records
(define-map transaction-feedback
    { order-identifier: uint, reviewer-address: principal }
    {
        quality-rating: uint,
        feedback-text: (string-ascii 500),
        review-block: uint
    }
)

;; Storage for conflict resolution records
(define-map conflict-records
    { dispute-identifier: uint }
    {
        disputed-order-id: uint,
        filing-party: principal,
        opposing-party: principal,
        dispute-description: (string-ascii 500),
        supporting-evidence: (string-ascii 1000),
        submission-block: uint,
        settlement-block: (optional uint),
        settlement-terms: (optional (string-ascii 500)),
        assigned-arbitrator: (optional principal)
    }
)

;; Storage for held payment funds
(define-map held-payment-funds
    { order-identifier: uint }
    { fund-amount: uint }
)

;; Storage for supplier security deposits
(define-map supplier-security-deposits
    { supplier-address: principal }
    { deposit-amount: uint }
)

;; Validates non-empty string content
(define-private (validate-string-content (input-text (string-ascii 1000)))
    (> (len input-text) u0)
)

;; Validates numeric value within acceptable boundaries
(define-private (validate-numeric-range (input-value uint) (lower-bound uint) (upper-bound uint))
    (and (>= input-value lower-bound) (<= input-value upper-bound))
)

;; Verifies listing record existence and validity
(define-private (verify-listing-exists (listing-identifier uint))
    (and 
        (> listing-identifier u0)
        (< listing-identifier (var-get next-available-listing-identifier))
        (is-some (map-get? marketplace-listings { listing-identifier: listing-identifier }))
    )
)

;; Verifies order record existence and validity
(define-private (verify-order-exists (order-identifier uint))
    (and 
        (> order-identifier u0)
        (< order-identifier (var-get next-available-order-identifier))
        (is-some (map-get? transaction-orders { order-identifier: order-identifier }))
    )
)

;; Verifies dispute record existence and validity
(define-private (verify-dispute-exists (dispute-identifier uint))
    (and 
        (> dispute-identifier u0)
        (< dispute-identifier (var-get next-available-dispute-identifier))
        (is-some (map-get? conflict-records { dispute-identifier: dispute-identifier }))
    )
)

;; Retrieves complete listing details
(define-read-only (fetch-listing-details (listing-identifier uint))
    (map-get? marketplace-listings { listing-identifier: listing-identifier })
)

;; Retrieves complete order details
(define-read-only (fetch-order-details (order-identifier uint))
    (map-get? transaction-orders { order-identifier: order-identifier })
)

;; Retrieves supplier profile information
(define-read-only (fetch-supplier-profile (supplier-address principal))
    (map-get? supplier-credentials { supplier-address: supplier-address })
)

;; Retrieves customer review data
(define-read-only (fetch-review-content (order-identifier uint) (reviewer-address principal))
    (map-get? transaction-feedback { order-identifier: order-identifier, reviewer-address: reviewer-address })
)

;; Retrieves dispute case information
(define-read-only (fetch-dispute-details (dispute-identifier uint))
    (map-get? conflict-records { dispute-identifier: dispute-identifier })
)

;; Retrieves escrow fund balance
(define-read-only (fetch-escrow-amount (order-identifier uint))
    (map-get? held-payment-funds { order-identifier: order-identifier })
)

;; Retrieves supplier collateral balance
(define-read-only (fetch-supplier-deposit (supplier-address principal))
    (map-get? supplier-security-deposits { supplier-address: supplier-address })
)

;; Returns current marketplace commission rate
(define-read-only (fetch-commission-rate)
    (var-get marketplace-commission-rate)
)

;; Returns minimum required collateral amount
(define-read-only (fetch-minimum-collateral)
    (var-get required-seller-collateral-minimum)
)

;; Computes platform commission for transaction
(define-read-only (compute-transaction-fee (payment-amount uint))
    (/ (* payment-amount (var-get marketplace-commission-rate)) u10000)
)

;; Registers new supplier with security deposit
(define-public (enroll-as-supplier (collateral-amount uint))
    (let (
        (existing-deposit (default-to u0 (get deposit-amount (map-get? supplier-security-deposits { supplier-address: tx-sender }))))
        (current-profile (map-get? supplier-credentials { supplier-address: tx-sender }))
        (updated-deposit-total (+ existing-deposit collateral-amount))
    )
        (asserts! (validate-numeric-range collateral-amount (var-get required-seller-collateral-minimum) u1000000000000) ERR-VALIDATION-FAILED)
        (asserts! (>= collateral-amount (var-get required-seller-collateral-minimum)) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))
        (map-set supplier-security-deposits
            { supplier-address: tx-sender }
            { deposit-amount: updated-deposit-total }
        )
        (match current-profile
            profile-data
                (map-set supplier-credentials
                    { supplier-address: tx-sender }
                    (merge profile-data { locked-collateral: updated-deposit-total })
                )
            (map-set supplier-credentials
                { supplier-address: tx-sender }
                {
                    completed-transactions: u0,
                    total-reviews: u0,
                    rating-average: u0,
                    locked-collateral: updated-deposit-total,
                    trust-score: u0,
                    registration-block: block-height
                }
            )
        )
        (ok true)
    )
)

;; Publishes new seed product listing
(define-public (publish-seed-listing 
    (crop-category (string-ascii 50))
    (seed-variety (string-ascii 50))
    (product-details (string-ascii 500))
    (unit-price uint)
    (stock-quantity uint)
    (germination-percentage uint)
    (days-to-maturity uint)
    (organic-certified bool)
    (listing-duration-blocks uint)
)
    (let (
        (listing-identifier (var-get next-available-listing-identifier))
        (supplier-profile (map-get? supplier-credentials { supplier-address: tx-sender }))
    )
        (asserts! (validate-string-content crop-category) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content seed-variety) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content product-details) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range unit-price u1 u1000000000000) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range stock-quantity u1 u1000000000) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range germination-percentage u0 u100) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range days-to-maturity u1 u1000) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range listing-duration-blocks u1 u1000000) ERR-VALIDATION-FAILED)
        (asserts! (is-some supplier-profile) ERR-PERMISSION-DENIED)
        (map-set marketplace-listings
            { listing-identifier: listing-identifier }
            {
                supplier-address: tx-sender,
                crop-category: crop-category,
                seed-variety: seed-variety,
                product-details: product-details,
                unit-price: unit-price,
                stock-quantity: stock-quantity,
                germination-percentage: germination-percentage,
                days-to-maturity: days-to-maturity,
                organic-certified: organic-certified,
                publication-block: block-height,
                expiration-block: (+ block-height listing-duration-blocks),
                current-status: order-state-pending
            }
        )
        (var-set next-available-listing-identifier (+ listing-identifier u1))
        (ok listing-identifier)
    )
)

;; Removes active listing from marketplace
(define-public (remove-listing (listing-identifier uint))
    (let (
        (listing-data (unwrap! (map-get? marketplace-listings { listing-identifier: listing-identifier }) ERR-RESOURCE-NOT-FOUND))
    )
        (asserts! (verify-listing-exists listing-identifier) ERR-VALIDATION-FAILED)
        (asserts! (is-eq tx-sender (get supplier-address listing-data)) ERR-PERMISSION-DENIED)
        (asserts! (is-eq (get current-status listing-data) order-state-pending) ERR-INVALID-STATE)
        (map-set marketplace-listings
            { listing-identifier: listing-identifier }
            (merge listing-data { current-status: order-state-cancelled })
        )
        (ok true)
    )
)

;; Initiates purchase transaction with escrow
(define-public (initiate-purchase 
    (listing-identifier uint) 
    (ordered-quantity uint)
    (delivery-location (string-ascii 200))
)
    (let (
        (listing-data (unwrap! (map-get? marketplace-listings { listing-identifier: listing-identifier }) ERR-RESOURCE-NOT-FOUND))
        (order-identifier (var-get next-available-order-identifier))
        (payment-amount (* (get unit-price listing-data) ordered-quantity))
        (commission-fee (compute-transaction-fee payment-amount))
    )
        (asserts! (verify-listing-exists listing-identifier) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range ordered-quantity u1 u1000000000) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content delivery-location) ERR-VALIDATION-FAILED)
        (asserts! (is-eq (get current-status listing-data) order-state-pending) ERR-INVALID-STATE)
        (asserts! (>= (get stock-quantity listing-data) ordered-quantity) ERR-INSUFFICIENT-BALANCE)
        (asserts! (< block-height (get expiration-block listing-data)) ERR-LISTING-EXPIRED)
        (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
        (map-set held-payment-funds
            { order-identifier: order-identifier }
            { fund-amount: payment-amount }
        )
        (map-set transaction-orders
            { order-identifier: order-identifier }
            {
                product-listing-id: listing-identifier,
                purchaser-address: tx-sender,
                supplier-address: (get supplier-address listing-data),
                ordered-quantity: ordered-quantity,
                payment-amount: payment-amount,
                delivery-location: delivery-location,
                order-creation-block: block-height,
                shipment-block: none,
                reception-block: none,
                transaction-state: order-state-confirmed
            }
        )
        (map-set marketplace-listings
            { listing-identifier: listing-identifier }
            (merge listing-data { 
                stock-quantity: (- (get stock-quantity listing-data) ordered-quantity),
                current-status: (if (is-eq (- (get stock-quantity listing-data) ordered-quantity) u0) order-state-confirmed order-state-pending)
            })
        )
        (var-set next-available-order-identifier (+ order-identifier u1))
        (ok order-identifier)
    )
)

;; Updates order status to shipped
(define-public (record-shipment (order-identifier uint))
    (let (
        (order-data (unwrap! (map-get? transaction-orders { order-identifier: order-identifier }) ERR-RESOURCE-NOT-FOUND))
    )
        (asserts! (verify-order-exists order-identifier) ERR-VALIDATION-FAILED)
        (asserts! (is-eq tx-sender (get supplier-address order-data)) ERR-PERMISSION-DENIED)
        (asserts! (is-eq (get transaction-state order-data) order-state-confirmed) ERR-INVALID-STATE)
        (map-set transaction-orders
            { order-identifier: order-identifier }
            (merge order-data {
                transaction-state: order-state-shipped,
                shipment-block: (some block-height)
            })
        )
        (ok true)
    )
)

;; Finalizes delivery and disburses payment
(define-public (finalize-delivery (order-identifier uint))
    (let (
        (order-data (unwrap! (map-get? transaction-orders { order-identifier: order-identifier }) ERR-RESOURCE-NOT-FOUND))
        (escrow-data (unwrap! (map-get? held-payment-funds { order-identifier: order-identifier }) ERR-RESOURCE-NOT-FOUND))
        (commission-fee (compute-transaction-fee (get payment-amount order-data)))
        (supplier-payout (- (get payment-amount order-data) commission-fee))
    )
        (asserts! (verify-order-exists order-identifier) ERR-VALIDATION-FAILED)
        (asserts! (is-eq tx-sender (get purchaser-address order-data)) ERR-PERMISSION-DENIED)
        (asserts! (is-eq (get transaction-state order-data) order-state-shipped) ERR-INVALID-STATE)
        (try! (as-contract (stx-transfer? supplier-payout tx-sender (get supplier-address order-data))))
        (try! (as-contract (stx-transfer? commission-fee tx-sender contract-administrator)))
        (map-delete held-payment-funds { order-identifier: order-identifier })
        (map-set transaction-orders
            { order-identifier: order-identifier }
            (merge order-data {
                transaction-state: order-state-delivered,
                reception-block: (some block-height)
            })
        )
        (let (
            (supplier-profile (unwrap! (map-get? supplier-credentials { supplier-address: (get supplier-address order-data) }) ERR-RESOURCE-NOT-FOUND))
        )
            (map-set supplier-credentials
                { supplier-address: (get supplier-address order-data) }
                (merge supplier-profile {
                    completed-transactions: (+ (get completed-transactions supplier-profile) u1)
                })
            )
        )
        (ok true)
    )
)

;; Records customer feedback for transaction
(define-public (record-transaction-review 
    (order-identifier uint) 
    (quality-rating uint) 
    (feedback-text (string-ascii 500))
)
    (let (
        (order-data (unwrap! (map-get? transaction-orders { order-identifier: order-identifier }) ERR-RESOURCE-NOT-FOUND))
        (previous-review (map-get? transaction-feedback { order-identifier: order-identifier, reviewer-address: tx-sender }))
    )
        (asserts! (verify-order-exists order-identifier) ERR-VALIDATION-FAILED)
        (asserts! (validate-numeric-range quality-rating u1 u5) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content feedback-text) ERR-VALIDATION-FAILED)
        (asserts! (is-eq (get transaction-state order-data) order-state-delivered) ERR-INVALID-STATE)
        (asserts! (or (is-eq tx-sender (get purchaser-address order-data)) (is-eq tx-sender (get supplier-address order-data))) ERR-PERMISSION-DENIED)
        (asserts! (is-none previous-review) ERR-REVIEW-ALREADY-SUBMITTED)
        (map-set transaction-feedback
            { order-identifier: order-identifier, reviewer-address: tx-sender }
            {
                quality-rating: quality-rating,
                feedback-text: feedback-text,
                review-block: block-height
            }
        )
        (if (is-eq tx-sender (get purchaser-address order-data))
            (let (
                (supplier-profile (unwrap! (map-get? supplier-credentials { supplier-address: (get supplier-address order-data) }) ERR-RESOURCE-NOT-FOUND))
                (existing-review-count (get total-reviews supplier-profile))
                (existing-average (get rating-average supplier-profile))
                (updated-review-count (+ existing-review-count u1))
                (updated-average (/ (+ (* existing-average existing-review-count) (* quality-rating u100)) updated-review-count))
            )
                (map-set supplier-credentials
                    { supplier-address: (get supplier-address order-data) }
                    (merge supplier-profile {
                        total-reviews: updated-review-count,
                        rating-average: updated-average,
                        trust-score: (+ (get trust-score supplier-profile) quality-rating)
                    })
                )
            )
            true
        )
        (ok true)
    )
)

;; Initiates formal dispute process
(define-public (initiate-dispute 
    (order-identifier uint) 
    (dispute-description (string-ascii 500))
    (supporting-evidence (string-ascii 1000))
)
    (let (
        (order-data (unwrap! (map-get? transaction-orders { order-identifier: order-identifier }) ERR-RESOURCE-NOT-FOUND))
        (dispute-identifier (var-get next-available-dispute-identifier))
    )
        (asserts! (verify-order-exists order-identifier) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content dispute-description) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content supporting-evidence) ERR-VALIDATION-FAILED)
        (asserts! (or (is-eq tx-sender (get purchaser-address order-data)) (is-eq tx-sender (get supplier-address order-data))) ERR-PERMISSION-DENIED)
        (asserts! (not (is-eq (get transaction-state order-data) order-state-disputed)) ERR-DISPUTE-ALREADY-FILED)
        (map-set conflict-records
            { dispute-identifier: dispute-identifier }
            {
                disputed-order-id: order-identifier,
                filing-party: tx-sender,
                opposing-party: (if (is-eq tx-sender (get purchaser-address order-data)) (get supplier-address order-data) (get purchaser-address order-data)),
                dispute-description: dispute-description,
                supporting-evidence: supporting-evidence,
                submission-block: block-height,
                settlement-block: none,
                settlement-terms: none,
                assigned-arbitrator: none
            }
        )
        (map-set transaction-orders
            { order-identifier: order-identifier }
            (merge order-data { transaction-state: order-state-disputed })
        )
        (var-set next-available-dispute-identifier (+ dispute-identifier u1))
        (ok dispute-identifier)
    )
)

;; Arbitrates and settles dispute case
(define-public (arbitrate-dispute 
    (dispute-identifier uint) 
    (settlement-terms (string-ascii 500))
    (refund-purchaser bool)
)
    (let (
        (dispute-data (unwrap! (map-get? conflict-records { dispute-identifier: dispute-identifier }) ERR-RESOURCE-NOT-FOUND))
        (disputed-order-id (get disputed-order-id dispute-data))
        (order-data (unwrap! (map-get? transaction-orders { order-identifier: disputed-order-id }) ERR-RESOURCE-NOT-FOUND))
        (escrow-data (unwrap! (map-get? held-payment-funds { order-identifier: disputed-order-id }) ERR-RESOURCE-NOT-FOUND))
    )
        (asserts! (verify-dispute-exists dispute-identifier) ERR-VALIDATION-FAILED)
        (asserts! (validate-string-content settlement-terms) ERR-VALIDATION-FAILED)
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get settlement-block dispute-data)) ERR-INVALID-RESOLUTION)
        (if refund-purchaser
            (try! (as-contract (stx-transfer? (get fund-amount escrow-data) tx-sender (get purchaser-address order-data))))
            (let (
                (commission-fee (compute-transaction-fee (get fund-amount escrow-data)))
                (supplier-payout (- (get fund-amount escrow-data) commission-fee))
            )
                (try! (as-contract (stx-transfer? supplier-payout tx-sender (get supplier-address order-data))))
                (try! (as-contract (stx-transfer? commission-fee tx-sender contract-administrator)))
            )
        )
        (map-delete held-payment-funds { order-identifier: disputed-order-id })
        (map-set conflict-records
            { dispute-identifier: dispute-identifier }
            (merge dispute-data {
                settlement-block: (some block-height),
                settlement-terms: (some settlement-terms),
                assigned-arbitrator: (some tx-sender)
            })
        )
        (map-set transaction-orders
            { order-identifier: disputed-order-id }
            (merge order-data { transaction-state: order-state-completed })
        )
        (ok true)
    )
)

;; Withdraws supplier collateral deposit
(define-public (withdraw-collateral (withdrawal-amount uint))
    (let (
        (current-deposit (unwrap! (map-get? supplier-security-deposits { supplier-address: tx-sender }) ERR-RESOURCE-NOT-FOUND))
        (remaining-balance (- (get deposit-amount current-deposit) withdrawal-amount))
    )
        (asserts! (validate-numeric-range withdrawal-amount u1 u1000000000000) ERR-VALIDATION-FAILED)
        (asserts! (>= (get deposit-amount current-deposit) withdrawal-amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (>= remaining-balance (var-get required-seller-collateral-minimum)) ERR-INVALID-AMOUNT)
        (try! (as-contract (stx-transfer? withdrawal-amount tx-sender tx-sender)))
        (map-set supplier-security-deposits
            { supplier-address: tx-sender }
            { deposit-amount: remaining-balance }
        )
        (let (
            (supplier-profile (unwrap! (map-get? supplier-credentials { supplier-address: tx-sender }) ERR-RESOURCE-NOT-FOUND))
        )
            (map-set supplier-credentials
                { supplier-address: tx-sender }
                (merge supplier-profile { locked-collateral: remaining-balance })
            )
        )
        (ok true)
    )
)

;; Modifies marketplace commission rate
(define-public (modify-commission-rate (updated-rate uint))
    (begin
        (asserts! (validate-numeric-range updated-rate u0 u1000) ERR-VALIDATION-FAILED)
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (var-set marketplace-commission-rate updated-rate)
        (ok true)
    )
)

;; Adjusts minimum collateral requirement
(define-public (adjust-collateral-requirement (updated-minimum uint))
    (begin
        (asserts! (validate-numeric-range updated-minimum u1 u1000000000000) ERR-VALIDATION-FAILED)
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (var-set required-seller-collateral-minimum updated-minimum)
        (ok true)
    )
)