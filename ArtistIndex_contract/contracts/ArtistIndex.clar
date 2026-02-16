;; title: ArtistIndex
;; version: 1.0.0
;; summary: Digital collectible artist reputation contract
;; description: Tracks authenticity, royalty compliance, and collection performance with metadata oracles for quality verification

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-parameters (err u104))
(define-constant err-not-oracle (err u105))
(define-constant err-invalid-score (err u106))

;; data vars
;;
(define-data-var next-artist-id uint u1)
(define-data-var next-collection-id uint u1)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% in basis points

;; data maps
;;

;; Artist registry - tracks verified artists
(define-map artists
    { artist-id: uint }
    {
        wallet: principal,
        name: (string-ascii 100),
        verified: bool,
        reputation-score: uint, ;; 0-10000 (100.00 scale)
        total-collections: uint,
        total-sales: uint,
        royalty-compliance-rate: uint, ;; 0-10000 (100.00% scale)
        created-at: uint,
        updated-at: uint
    }
)

;; Reverse lookup: wallet to artist-id
(define-map wallet-to-artist
    { wallet: principal }
    { artist-id: uint }
)

;; Collection registry
(define-map collections
    { collection-id: uint }
    {
        artist-id: uint,
        name: (string-ascii 100),
        description: (string-utf8 500),
        total-items: uint,
        verified-items: uint,
        floor-price: uint,
        total-volume: uint,
        royalty-percentage: uint, ;; in basis points (e.g., 500 = 5%)
        authenticity-verified: bool,
        quality-score: uint, ;; 0-10000 from oracle
        created-at: uint,
        updated-at: uint
    }
)

;; Track individual item authenticity
(define-map collection-items
    { collection-id: uint, item-id: uint }
    {
        owner: principal,
        authentic: bool,
        metadata-hash: (string-ascii 64),
        oracle-verified: bool,
        verification-timestamp: uint
    }
)

;; Royalty payment tracking
(define-map royalty-payments
    { collection-id: uint, payment-id: uint }
    {
        from: principal,
        to: principal,
        amount: uint,
        compliant: bool,
        timestamp: uint
    }
)

;; Oracle registry for quality verification
(define-map oracles
    { oracle: principal }
    {
        active: bool,
        reputation: uint,
        total-verifications: uint
    }
)

;; Artist performance metrics
(define-map artist-metrics
    { artist-id: uint, period: uint } ;; period = block height / 4320 (approximately 30 days)
    {
        sales-count: uint,
        volume: uint,
        royalty-collected: uint,
        compliance-violations: uint
    }
)

;; public functions
;;

;; Register a new artist
(define-public (register-artist (name (string-ascii 100)))
    (let
        (
            (artist-id (var-get next-artist-id))
        )
        ;; Check if wallet is already registered
        (asserts! (is-none (map-get? wallet-to-artist { wallet: tx-sender })) err-already-exists)

        ;; Create artist record
        (map-set artists
            { artist-id: artist-id }
            {
                wallet: tx-sender,
                name: name,
                verified: false,
                reputation-score: u5000, ;; Start at 50.00
                total-collections: u0,
                total-sales: u0,
                royalty-compliance-rate: u10000, ;; Start at 100%
                created-at: stacks-block-height,
                updated-at: stacks-block-height
            }
        )

        ;; Create reverse lookup
        (map-set wallet-to-artist
            { wallet: tx-sender }
            { artist-id: artist-id }
        )

        ;; Increment counter
        (var-set next-artist-id (+ artist-id u1))

        (ok artist-id)
    )
)

;; Verify an artist (owner only)
(define-public (verify-artist (artist-id uint))
    (let
        (
            (artist (unwrap! (map-get? artists { artist-id: artist-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set artists
            { artist-id: artist-id }
            (merge artist { verified: true, updated-at: stacks-block-height })
        )

        (ok true)
    )
)

;; Create a new collection
(define-public (create-collection
    (name (string-ascii 100))
    (description (string-utf8 500))
    (total-items uint)
    (royalty-percentage uint))
    (let
        (
            (artist-lookup (unwrap! (map-get? wallet-to-artist { wallet: tx-sender }) err-unauthorized))
            (artist-id (get artist-id artist-lookup))
            (artist (unwrap! (map-get? artists { artist-id: artist-id }) err-not-found))
            (collection-id (var-get next-collection-id))
        )
        ;; Validate royalty percentage (max 50% = 5000 basis points)
        (asserts! (<= royalty-percentage u5000) err-invalid-parameters)

        ;; Create collection
        (map-set collections
            { collection-id: collection-id }
            {
                artist-id: artist-id,
                name: name,
                description: description,
                total-items: total-items,
                verified-items: u0,
                floor-price: u0,
                total-volume: u0,
                royalty-percentage: royalty-percentage,
                authenticity-verified: false,
                quality-score: u0,
                created-at: stacks-block-height,
                updated-at: stacks-block-height
            }
        )

        ;; Update artist stats
        (map-set artists
            { artist-id: artist-id }
            (merge artist {
                total-collections: (+ (get total-collections artist) u1),
                updated-at: stacks-block-height
            })
        )

        ;; Increment counter
        (var-set next-collection-id (+ collection-id u1))

        (ok collection-id)
    )
)

;; Register an oracle (owner only)
(define-public (register-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracles { oracle: oracle })) err-already-exists)

        (map-set oracles
            { oracle: oracle }
            {
                active: true,
                reputation: u10000,
                total-verifications: u0
            }
        )

        (ok true)
    )
)

;; Oracle verifies collection quality
(define-public (verify-collection-quality (collection-id uint) (quality-score uint))
    (let
        (
            (oracle-data (unwrap! (map-get? oracles { oracle: tx-sender }) err-not-oracle))
            (collection (unwrap! (map-get? collections { collection-id: collection-id }) err-not-found))
        )
        (asserts! (get active oracle-data) err-unauthorized)
        (asserts! (<= quality-score u10000) err-invalid-score)

        ;; Update collection quality
        (map-set collections
            { collection-id: collection-id }
            (merge collection {
                quality-score: quality-score,
                authenticity-verified: true,
                updated-at: stacks-block-height
            })
        )

        ;; Update oracle stats
        (map-set oracles
            { oracle: tx-sender }
            (merge oracle-data {
                total-verifications: (+ (get total-verifications oracle-data) u1)
            })
        )

        (ok true)
    )
)

;; Verify individual item authenticity
(define-public (verify-item
    (collection-id uint)
    (item-id uint)
    (metadata-hash (string-ascii 64))
    (authentic bool))
    (let
        (
            (oracle-data (unwrap! (map-get? oracles { oracle: tx-sender }) err-not-oracle))
            (collection (unwrap! (map-get? collections { collection-id: collection-id }) err-not-found))
        )
        (asserts! (get active oracle-data) err-unauthorized)

        ;; Record item verification
        (map-set collection-items
            { collection-id: collection-id, item-id: item-id }
            {
                owner: tx-sender,
                authentic: authentic,
                metadata-hash: metadata-hash,
                oracle-verified: true,
                verification-timestamp: stacks-block-height
            }
        )

        ;; Update collection verified items count if authentic
        (if authentic
            (map-set collections
                { collection-id: collection-id }
                (merge collection {
                    verified-items: (+ (get verified-items collection) u1),
                    updated-at: stacks-block-height
                })
            )
            true
        )

        (ok true)
    )
)

;; Record a royalty payment
(define-public (record-royalty-payment
    (collection-id uint)
    (payment-id uint)
    (artist principal)
    (amount uint)
    (compliant bool))
    (let
        (
            (collection (unwrap! (map-get? collections { collection-id: collection-id }) err-not-found))
            (artist-lookup (unwrap! (map-get? wallet-to-artist { wallet: artist }) err-not-found))
            (artist-id (get artist-id artist-lookup))
            (artist-data (unwrap! (map-get? artists { artist-id: artist-id }) err-not-found))
            (period (/ stacks-block-height u4320))
        )
        ;; Record payment
        (map-set royalty-payments
            { collection-id: collection-id, payment-id: payment-id }
            {
                from: tx-sender,
                to: artist,
                amount: amount,
                compliant: compliant,
                timestamp: stacks-block-height
            }
        )

        ;; Update artist metrics
        (let
            (
                (current-metrics (default-to
                    { sales-count: u0, volume: u0, royalty-collected: u0, compliance-violations: u0 }
                    (map-get? artist-metrics { artist-id: artist-id, period: period })
                ))
            )
            (map-set artist-metrics
                { artist-id: artist-id, period: period }
                {
                    sales-count: (+ (get sales-count current-metrics) u1),
                    volume: (+ (get volume current-metrics) amount),
                    royalty-collected: (+ (get royalty-collected current-metrics) amount),
                    compliance-violations: (if compliant
                        (get compliance-violations current-metrics)
                        (+ (get compliance-violations current-metrics) u1)
                    )
                }
            )
        )

        ;; Update collection volume
        (map-set collections
            { collection-id: collection-id }
            (merge collection {
                total-volume: (+ (get total-volume collection) amount),
                updated-at: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Update artist reputation score (owner or oracle)
(define-public (update-reputation (artist-id uint) (new-score uint))
    (let
        (
            (artist (unwrap! (map-get? artists { artist-id: artist-id }) err-not-found))
            (is-oracle (is-some (map-get? oracles { oracle: tx-sender })))
        )
        (asserts! (or (is-eq tx-sender contract-owner) is-oracle) err-unauthorized)
        (asserts! (<= new-score u10000) err-invalid-score)

        (map-set artists
            { artist-id: artist-id }
            (merge artist {
                reputation-score: new-score,
                updated-at: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Update collection floor price
(define-public (update-floor-price (collection-id uint) (new-price uint))
    (let
        (
            (collection (unwrap! (map-get? collections { collection-id: collection-id }) err-not-found))
            (artist-lookup (unwrap! (map-get? wallet-to-artist { wallet: tx-sender }) err-unauthorized))
            (artist-id (get artist-id artist-lookup))
        )
        ;; Verify the caller is the artist who owns the collection
        (asserts! (is-eq artist-id (get artist-id collection)) err-unauthorized)

        (map-set collections
            { collection-id: collection-id }
            (merge collection {
                floor-price: new-price,
                updated-at: stacks-block-height
            })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get artist by ID
(define-read-only (get-artist (artist-id uint))
    (ok (map-get? artists { artist-id: artist-id }))
)

;; Get artist by wallet
(define-read-only (get-artist-by-wallet (wallet principal))
    (match (map-get? wallet-to-artist { wallet: wallet })
        lookup (ok (map-get? artists { artist-id: (get artist-id lookup) }))
        (ok none)
    )
)

;; Get collection by ID
(define-read-only (get-collection (collection-id uint))
    (ok (map-get? collections { collection-id: collection-id }))
)

;; Get collection item verification status
(define-read-only (get-item-verification (collection-id uint) (item-id uint))
    (ok (map-get? collection-items { collection-id: collection-id, item-id: item-id }))
)

;; Get artist performance metrics for a period
(define-read-only (get-artist-metrics (artist-id uint) (period uint))
    (ok (map-get? artist-metrics { artist-id: artist-id, period: period }))
)

;; Get current artist metrics (current period)
(define-read-only (get-current-artist-metrics (artist-id uint))
    (let
        (
            (current-period (/ stacks-block-height u4320))
        )
        (ok (map-get? artist-metrics { artist-id: artist-id, period: current-period }))
    )
)

;; Get royalty payment details
(define-read-only (get-royalty-payment (collection-id uint) (payment-id uint))
    (ok (map-get? royalty-payments { collection-id: collection-id, payment-id: payment-id }))
)

;; Check if address is an oracle
(define-read-only (is-oracle (address principal))
    (match (map-get? oracles { oracle: address })
        oracle-data (ok (get active oracle-data))
        (ok false)
    )
)

;; Get oracle info
(define-read-only (get-oracle-info (oracle principal))
    (ok (map-get? oracles { oracle: oracle }))
)

;; Calculate artist's overall compliance rate
(define-read-only (get-compliance-rate (artist-id uint))
    (match (map-get? artists { artist-id: artist-id })
        artist (ok (get royalty-compliance-rate artist))
        err-not-found
    )
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Get next artist ID
(define-read-only (get-next-artist-id)
    (ok (var-get next-artist-id))
)

;; Get next collection ID
(define-read-only (get-next-collection-id)
    (ok (var-get next-collection-id))
)

;; private functions
;;

;; Calculate compliance rate (helper for future use)
(define-private (calculate-compliance-rate (compliant-payments uint) (total-payments uint))
    (if (is-eq total-payments u0)
        u10000
        (/ (* compliant-payments u10000) total-payments)
    )
)
