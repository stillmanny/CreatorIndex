;; title: CreatorIndex
;; version: 1.0.0
;; summary: Digital artisan economy protocol for creator platform growth
;; description: Issues synthetic tokens pegged to creator platform growth,
;;              content monetization infrastructure, and independent producer revenue acceleration

;; traits
;;

;; token definitions
(define-fungible-token creator-index-token)

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_CREATOR_EXISTS (err u101))
(define-constant ERR_CREATOR_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_CONTENT_NOT_FOUND (err u105))
(define-constant ERR_ALREADY_SUBSCRIBED (err u106))
(define-constant ERR_NOT_SUBSCRIBED (err u107))
(define-constant ERR_INVALID_TIER (err u108))
(define-constant ERR_CREATOR_INACTIVE (err u109))

;; Platform fee basis points (1% = 100 basis points)
(define-constant PLATFORM_FEE_BPS u250) ;; 2.5% platform fee
(define-constant BPS_DENOMINATOR u10000)
(define-constant GROWTH_MULTIPLIER u100) ;; Base multiplier for token rewards

;; data vars
(define-data-var total-creators uint u0)
(define-data-var total-content uint u0)
(define-data-var platform-treasury uint u0)
(define-data-var next-content-id uint u1)
(define-data-var token-price uint u1000000) ;; Price in microSTX (1 STX = 1M microSTX)

;; data maps

;; Creator profile with platform metrics
(define-map creators
    principal
    {
        name: (string-utf8 64),
        registered-at: uint,
        total-revenue: uint,
        subscriber-count: uint,
        content-count: uint,
        growth-index: uint,
        is-active: bool
    }
)

;; Content registry for monetization
(define-map content
    uint
    {
        creator: principal,
        title: (string-utf8 128),
        price: uint,
        created-at: uint,
        purchase-count: uint,
        total-revenue: uint
    }
)

;; Subscription tiers for creators
(define-map subscription-tiers
    { creator: principal, tier: uint }
    {
        name: (string-utf8 32),
        price-per-block: uint,
        benefits-hash: (buff 32)
    }
)

;; Active subscriptions
(define-map subscriptions
    { subscriber: principal, creator: principal }
    {
        tier: uint,
        started-at: uint,
        expires-at: uint,
        total-paid: uint
    }
)

;; Content purchases
(define-map content-purchases
    { buyer: principal, content-id: uint }
    {
        purchased-at: uint,
        price-paid: uint
    }
)

;; Creator token balances for synthetic tokens
(define-map creator-token-balances
    { holder: principal, creator: principal }
    uint
)

;; Total synthetic tokens issued per creator
(define-map creator-token-supply
    principal
    uint
)

;; public functions

;; Register as a creator on the platform
(define-public (register-creator (name (string-utf8 64)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? creators caller)) ERR_CREATOR_EXISTS)
        (map-set creators caller {
            name: name,
            registered-at: stacks-block-height,
            total-revenue: u0,
            subscriber-count: u0,
            content-count: u0,
            growth-index: u100,
            is-active: true
        })
        (map-set creator-token-supply caller u0)
        (var-set total-creators (+ (var-get total-creators) u1))
        (ok true)
    )
)

;; Deactivate creator account
(define-public (deactivate-creator)
    (let
        (
            (caller tx-sender)
            (creator-data (unwrap! (map-get? creators caller) ERR_CREATOR_NOT_FOUND))
        )
        (map-set creators caller (merge creator-data { is-active: false }))
        (ok true)
    )
)

;; Reactivate creator account
(define-public (reactivate-creator)
    (let
        (
            (caller tx-sender)
            (creator-data (unwrap! (map-get? creators caller) ERR_CREATOR_NOT_FOUND))
        )
        (map-set creators caller (merge creator-data { is-active: true }))
        (ok true)
    )
)

;; Publish new content
(define-public (publish-content (title (string-utf8 128)) (price uint))
    (let
        (
            (caller tx-sender)
            (creator-data (unwrap! (map-get? creators caller) ERR_CREATOR_NOT_FOUND))
            (content-id (var-get next-content-id))
        )
        (asserts! (get is-active creator-data) ERR_CREATOR_INACTIVE)
        (asserts! (> price u0) ERR_INVALID_AMOUNT)

        (map-set content content-id {
            creator: caller,
            title: title,
            price: price,
            created-at: stacks-block-height,
            purchase-count: u0,
            total-revenue: u0
        })

        (map-set creators caller (merge creator-data {
            content-count: (+ (get content-count creator-data) u1)
        }))

        (var-set next-content-id (+ content-id u1))
        (var-set total-content (+ (var-get total-content) u1))
        (ok content-id)
    )
)

;; Purchase content
(define-public (purchase-content (content-id uint))
    (let
        (
            (buyer tx-sender)
            (content-data (unwrap! (map-get? content content-id) ERR_CONTENT_NOT_FOUND))
            (creator (get creator content-data))
            (price (get price content-data))
            (platform-fee (/ (* price PLATFORM_FEE_BPS) BPS_DENOMINATOR))
            (creator-revenue (- price platform-fee))
            (creator-data (unwrap! (map-get? creators creator) ERR_CREATOR_NOT_FOUND))
        )
        (asserts! (get is-active creator-data) ERR_CREATOR_INACTIVE)

        ;; Transfer STX from buyer to creator
        (try! (stx-transfer? creator-revenue buyer creator))
        ;; Transfer platform fee to contract
        (try! (stx-transfer? platform-fee buyer (as-contract tx-sender)))

        ;; Record purchase
        (map-set content-purchases { buyer: buyer, content-id: content-id } {
            purchased-at: stacks-block-height,
            price-paid: price
        })

        ;; Update content stats
        (map-set content content-id (merge content-data {
            purchase-count: (+ (get purchase-count content-data) u1),
            total-revenue: (+ (get total-revenue content-data) creator-revenue)
        }))

        ;; Update creator stats and growth index
        (let
            (
                (new-revenue (+ (get total-revenue creator-data) creator-revenue))
                (new-growth-index (calculate-growth-index
                    (+ (get content-count creator-data) u1)
                    (get subscriber-count creator-data)
                    new-revenue))
            )
            (map-set creators creator (merge creator-data {
                total-revenue: new-revenue,
                growth-index: new-growth-index
            }))
        )

        ;; Update platform treasury
        (var-set platform-treasury (+ (var-get platform-treasury) platform-fee))

        ;; Mint creator tokens as reward
        (try! (mint-creator-tokens creator buyer creator-revenue))

        (ok true)
    )
)

;; Setup subscription tier
(define-public (setup-subscription-tier
    (tier uint)
    (name (string-utf8 32))
    (price-per-block uint)
    (benefits-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (creator-data (unwrap! (map-get? creators caller) ERR_CREATOR_NOT_FOUND))
        )
        (asserts! (get is-active creator-data) ERR_CREATOR_INACTIVE)
        (asserts! (and (>= tier u1) (<= tier u3)) ERR_INVALID_TIER)
        (asserts! (> price-per-block u0) ERR_INVALID_AMOUNT)

        (map-set subscription-tiers { creator: caller, tier: tier } {
            name: name,
            price-per-block: price-per-block,
            benefits-hash: benefits-hash
        })
        (ok true)
    )
)

;; Subscribe to a creator
(define-public (subscribe (creator principal) (tier uint) (duration-blocks uint))
    (let
        (
            (subscriber tx-sender)
            (creator-data (unwrap! (map-get? creators creator) ERR_CREATOR_NOT_FOUND))
            (tier-data (unwrap! (map-get? subscription-tiers { creator: creator, tier: tier }) ERR_INVALID_TIER))
            (total-cost (* (get price-per-block tier-data) duration-blocks))
            (platform-fee (/ (* total-cost PLATFORM_FEE_BPS) BPS_DENOMINATOR))
            (creator-revenue (- total-cost platform-fee))
            (existing-sub (map-get? subscriptions { subscriber: subscriber, creator: creator }))
        )
        (asserts! (get is-active creator-data) ERR_CREATOR_INACTIVE)
        (asserts! (> duration-blocks u0) ERR_INVALID_AMOUNT)

        ;; Check if already has active subscription
        (asserts! (or
            (is-none existing-sub)
            (< (get expires-at (unwrap-panic existing-sub)) stacks-block-height))
            ERR_ALREADY_SUBSCRIBED)

        ;; Transfer payments
        (try! (stx-transfer? creator-revenue subscriber creator))
        (try! (stx-transfer? platform-fee subscriber (as-contract tx-sender)))

        ;; Create subscription
        (map-set subscriptions { subscriber: subscriber, creator: creator } {
            tier: tier,
            started-at: stacks-block-height,
            expires-at: (+ stacks-block-height duration-blocks),
            total-paid: total-cost
        })

        ;; Update creator stats
        (let
            (
                (new-subscriber-count (+ (get subscriber-count creator-data) u1))
                (new-revenue (+ (get total-revenue creator-data) creator-revenue))
                (new-growth-index (calculate-growth-index
                    (get content-count creator-data)
                    new-subscriber-count
                    new-revenue))
            )
            (map-set creators creator (merge creator-data {
                subscriber-count: new-subscriber-count,
                total-revenue: new-revenue,
                growth-index: new-growth-index
            }))
        )

        ;; Update treasury and mint tokens
        (var-set platform-treasury (+ (var-get platform-treasury) platform-fee))
        (try! (mint-creator-tokens creator subscriber creator-revenue))

        (ok true)
    )
)

;; Renew subscription
(define-public (renew-subscription (creator principal) (additional-blocks uint))
    (let
        (
            (subscriber tx-sender)
            (creator-data (unwrap! (map-get? creators creator) ERR_CREATOR_NOT_FOUND))
            (sub-data (unwrap! (map-get? subscriptions { subscriber: subscriber, creator: creator }) ERR_NOT_SUBSCRIBED))
            (tier-data (unwrap! (map-get? subscription-tiers { creator: creator, tier: (get tier sub-data) }) ERR_INVALID_TIER))
            (total-cost (* (get price-per-block tier-data) additional-blocks))
            (platform-fee (/ (* total-cost PLATFORM_FEE_BPS) BPS_DENOMINATOR))
            (creator-revenue (- total-cost platform-fee))
            (new-expiry (+ (get expires-at sub-data) additional-blocks))
        )
        (asserts! (get is-active creator-data) ERR_CREATOR_INACTIVE)
        (asserts! (> additional-blocks u0) ERR_INVALID_AMOUNT)

        ;; Transfer payments
        (try! (stx-transfer? creator-revenue subscriber creator))
        (try! (stx-transfer? platform-fee subscriber (as-contract tx-sender)))

        ;; Update subscription
        (map-set subscriptions { subscriber: subscriber, creator: creator } (merge sub-data {
            expires-at: new-expiry,
            total-paid: (+ (get total-paid sub-data) total-cost)
        }))

        ;; Update creator revenue
        (map-set creators creator (merge creator-data {
            total-revenue: (+ (get total-revenue creator-data) creator-revenue)
        }))

        ;; Update treasury and mint tokens
        (var-set platform-treasury (+ (var-get platform-treasury) platform-fee))
        (try! (mint-creator-tokens creator subscriber creator-revenue))

        (ok true)
    )
)

;; Buy creator index tokens with STX
(define-public (buy-creator-tokens (amount uint))
    (let
        (
            (buyer tx-sender)
            (cost (* amount (var-get token-price)))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? cost buyer (as-contract tx-sender)))
        (try! (ft-mint? creator-index-token amount buyer))
        (var-set platform-treasury (+ (var-get platform-treasury) cost))
        (ok amount)
    )
)

;; Transfer creator-specific synthetic tokens
(define-public (transfer-creator-tokens (creator principal) (amount uint) (recipient principal))
    (let
        (
            (sender tx-sender)
            (sender-balance (default-to u0 (map-get? creator-token-balances { holder: sender, creator: creator })))
        )
        (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (map-set creator-token-balances { holder: sender, creator: creator } (- sender-balance amount))
        (map-set creator-token-balances { holder: recipient, creator: creator }
            (+ (default-to u0 (map-get? creator-token-balances { holder: recipient, creator: creator })) amount))
        (ok true)
    )
)

;; Admin: Update token price
(define-public (set-token-price (new-price uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (> new-price u0) ERR_INVALID_AMOUNT)
        (var-set token-price new-price)
        (ok true)
    )
)

;; Admin: Withdraw platform fees
(define-public (withdraw-treasury (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (<= amount (var-get platform-treasury)) ERR_INSUFFICIENT_BALANCE)
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (var-set platform-treasury (- (var-get platform-treasury) amount))
        (ok true)
    )
)

;; read only functions

;; Get creator profile
(define-read-only (get-creator (creator principal))
    (map-get? creators creator)
)

;; Get content details
(define-read-only (get-content (content-id uint))
    (map-get? content content-id)
)

;; Get subscription details
(define-read-only (get-subscription (subscriber principal) (creator principal))
    (map-get? subscriptions { subscriber: subscriber, creator: creator })
)

;; Check if subscription is active
(define-read-only (is-subscription-active (subscriber principal) (creator principal))
    (match (map-get? subscriptions { subscriber: subscriber, creator: creator })
        sub-data (>= (get expires-at sub-data) stacks-block-height)
        false
    )
)

;; Get subscription tier info
(define-read-only (get-subscription-tier (creator principal) (tier uint))
    (map-get? subscription-tiers { creator: creator, tier: tier })
)

;; Get creator-specific token balance
(define-read-only (get-creator-token-balance (holder principal) (creator principal))
    (default-to u0 (map-get? creator-token-balances { holder: holder, creator: creator }))
)

;; Get total supply of creator-specific tokens
(define-read-only (get-creator-token-supply (creator principal))
    (default-to u0 (map-get? creator-token-supply creator))
)

;; Get platform stats
(define-read-only (get-platform-stats)
    {
        total-creators: (var-get total-creators),
        total-content: (var-get total-content),
        platform-treasury: (var-get platform-treasury),
        token-price: (var-get token-price)
    }
)

;; Check if user purchased content
(define-read-only (has-purchased-content (buyer principal) (content-id uint))
    (is-some (map-get? content-purchases { buyer: buyer, content-id: content-id }))
)

;; Get creator growth index
(define-read-only (get-growth-index (creator principal))
    (match (map-get? creators creator)
        creator-data (some (get growth-index creator-data))
        none
    )
)

;; Get fungible token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance creator-index-token account))
)

;; Get total supply of index tokens
(define-read-only (get-total-supply)
    (ok (ft-get-supply creator-index-token))
)

;; private functions

;; Calculate growth index based on creator metrics
(define-private (calculate-growth-index (content-count uint) (subscriber-count uint) (revenue uint))
    (let
        (
            (content-score (* content-count u10))
            (subscriber-score (* subscriber-count u25))
            (revenue-score (/ revenue u100000)) ;; Normalize revenue
        )
        (+ u100 (+ content-score (+ subscriber-score revenue-score)))
    )
)

;; Mint creator-specific synthetic tokens based on transaction value
(define-private (mint-creator-tokens (creator principal) (recipient principal) (value uint))
    (let
        (
            (creator-data (unwrap! (map-get? creators creator) ERR_CREATOR_NOT_FOUND))
            (growth-index (get growth-index creator-data))
            (token-amount (/ (* value growth-index) (* GROWTH_MULTIPLIER u1000000)))
            (current-balance (default-to u0 (map-get? creator-token-balances { holder: recipient, creator: creator })))
            (current-supply (default-to u0 (map-get? creator-token-supply creator)))
        )
        (if (> token-amount u0)
            (begin
                (map-set creator-token-balances { holder: recipient, creator: creator } (+ current-balance token-amount))
                (map-set creator-token-supply creator (+ current-supply token-amount))
                (ok token-amount)
            )
            (ok u0)
        )
    )
)
