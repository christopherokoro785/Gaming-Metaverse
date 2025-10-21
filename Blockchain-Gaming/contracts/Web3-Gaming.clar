;; Gaming Asset Marketplace Contract
;; A decentralized platform for minting, trading, and managing in-game digital assets
;; Supports player progression tracking, asset ownership verification, peer-to-peer marketplace functionality,
;; asset rental system, and achievement-based rewards

;; Error Constants - All validation and authorization errors
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ASSET-NOT-FOUND (err u101))
(define-constant ERR-FORBIDDEN-ACTION (err u102))
(define-constant ERR-INVALID-PARAMETERS (err u103))
(define-constant ERR-INVALID-PRICE-AMOUNT (err u104))
(define-constant ERR-ASSET-ALREADY-RENTED (err u105))
(define-constant ERR-RENTAL-NOT-FOUND (err u106))
(define-constant ERR-RENTAL-PERIOD-ACTIVE (err u107))
(define-constant ERR-ACHIEVEMENT-NOT-FOUND (err u108))
(define-constant ERR-ACHIEVEMENT-ALREADY-CLAIMED (err u109))

;; System Configuration Constants
(define-constant contract-administrator tx-sender)
(define-constant maximum-player-level u100)
(define-constant maximum-experience-points u10000)
(define-constant metadata-uri-character-limit u256)
(define-constant batch-operation-limit u10)
(define-constant minimum-rental-duration u144)
(define-constant maximum-rental-duration u52560)

;; Primary data storage for all minted gaming assets
(define-map digital-assets 
    { asset-identifier: uint }
    { 
        current-owner: principal, 
        metadata-location: (string-utf8 256), 
        is-transferable: bool 
    })

;; Storage for marketplace listing information
(define-map active-marketplace-listings
    { asset-identifier: uint }
    { 
        listing-owner: principal, 
        asking-price: uint, 
        listing-block-height: uint 
    })

;; Player progression and statistics tracking
(define-map player-progression-data
    { player-address: principal }
    { 
        total-experience: uint, 
        current-level: uint 
    })

;; Asset rental tracking system
(define-map asset-rental-agreements
    { asset-identifier: uint }
    {
        asset-owner: principal,
        current-renter: principal,
        rental-price-per-block: uint,
        rental-start-block: uint,
        rental-end-block: uint,
        total-rental-paid: uint
    })

;; Achievement definitions and requirements
(define-map achievement-definitions
    { achievement-identifier: uint }
    {
        achievement-name: (string-utf8 256),
        required-level: uint,
        required-experience: uint,
        reward-amount: uint,
        is-active: bool
    })

;; Player achievement claims tracking
(define-map player-achievement-claims
    { player-address: principal, achievement-identifier: uint }
    { 
        has-claimed: bool,
        claim-block-height: uint 
    })

;; Sequential counter for generating unique asset identifiers
(define-data-var next-asset-identifier uint u0)

;; Sequential counter for generating unique achievement identifiers
(define-data-var next-achievement-identifier uint u0)

;; Validates that an asset exists and returns its complete data
(define-private (verify-and-retrieve-asset (asset-identifier uint))
    (let ((asset-data (map-get? digital-assets { asset-identifier: asset-identifier })))
        (asserts! (and 
                (is-some asset-data)
                (<= asset-identifier (var-get next-asset-identifier)))
            ERR-ASSET-NOT-FOUND)
        (ok (unwrap-panic asset-data))))

;; Checks if metadata URI meets length requirements
(define-private (is-valid-metadata-uri (uri-string (string-utf8 256)))
    (let ((string-length (len uri-string)))
        (and 
            (> string-length u0)
            (<= string-length metadata-uri-character-limit))))

;; Validates rental duration parameters
(define-private (is-valid-rental-duration (duration-blocks uint))
    (and
        (>= duration-blocks minimum-rental-duration)
        (<= duration-blocks maximum-rental-duration)))

;; Checks if a rental period has expired
(define-private (has-rental-expired (rental-end-block uint))
    (>= block-height rental-end-block))

;; Creates a single new gaming asset with specified properties
(define-private (create-individual-asset 
    (metadata-location (string-utf8 256))
    (can-be-transferred bool))
    (let 
        ((new-asset-id (+ (var-get next-asset-identifier) u1)))
        (asserts! (is-valid-metadata-uri metadata-location) ERR-INVALID-PARAMETERS)
        (map-set digital-assets
            { asset-identifier: new-asset-id }
            { 
                current-owner: contract-administrator,
                metadata-location: metadata-location,
                is-transferable: can-be-transferred 
            })
        (var-set next-asset-identifier new-asset-id)
        (ok new-asset-id)))

;; Processes transfer of a single asset to a new owner
(define-private (process-individual-transfer 
    (asset-identifier uint)
    (new-owner principal))
    (let 
        ((asset-data (unwrap-panic (verify-and-retrieve-asset asset-identifier))))
        (asserts! (and
                (is-eq (get current-owner asset-data) tx-sender)
                (get is-transferable asset-data)
                (not (is-eq new-owner tx-sender)))
            ERR-FORBIDDEN-ACTION)
        (map-set digital-assets
            { asset-identifier: asset-identifier }
            { 
                current-owner: new-owner,
                metadata-location: (get metadata-location asset-data),
                is-transferable: (get is-transferable asset-data) 
            })
        (ok true)))

;; Creates multiple gaming assets in a single transaction
(define-public (create-multiple-assets 
    (metadata-locations (list 10 (string-utf8 256))) 
    (transferability-flags (list 10 bool)))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (and 
            (> (len metadata-locations) u0)
            (<= (len metadata-locations) batch-operation-limit)
            (is-eq (len metadata-locations) (len transferability-flags))) 
            ERR-INVALID-PARAMETERS)
        (let ((created-asset-ids 
            (map create-individual-asset 
                metadata-locations 
                transferability-flags)))
            (ok created-asset-ids))))

;; Transfers multiple assets to different recipients in one transaction
(define-public (transfer-multiple-assets 
    (asset-identifiers (list 10 uint)) 
    (recipient-addresses (list 10 principal)))
    (begin
        (asserts! (and 
            (> (len asset-identifiers) u0)
            (<= (len asset-identifiers) batch-operation-limit)
            (is-eq (len asset-identifiers) (len recipient-addresses))) 
            ERR-INVALID-PARAMETERS)
        (let ((transfer-results 
            (map process-individual-transfer 
                asset-identifiers 
                recipient-addresses)))
            (ok transfer-results))))

;; Mints a single new gaming asset with metadata
(define-public (mint-single-asset (metadata-location (string-utf8 256)) (can-be-transferred bool))
    (let
        ((new-asset-id (+ (var-get next-asset-identifier) u1)))
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-metadata-uri metadata-location) ERR-INVALID-PARAMETERS)
        (map-set digital-assets
            { asset-identifier: new-asset-id }
            { 
                current-owner: tx-sender,
                metadata-location: metadata-location,
                is-transferable: can-be-transferred 
            })
        (var-set next-asset-identifier new-asset-id)
        (ok new-asset-id)))

;; Transfers ownership of a single asset to another player
(define-public (transfer-single-asset (asset-identifier uint) (recipient-address principal))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (let ((asset-data (try! (verify-and-retrieve-asset asset-identifier))))
            (asserts! (and
                    (is-eq (get current-owner asset-data) tx-sender)
                    (get is-transferable asset-data)
                    (not (is-eq recipient-address tx-sender)))
                ERR-FORBIDDEN-ACTION)
            (map-set digital-assets
                { asset-identifier: asset-identifier }
                { 
                    current-owner: recipient-address,
                    metadata-location: (get metadata-location asset-data),
                    is-transferable: (get is-transferable asset-data) 
                })
            (ok true))))

;; Lists an asset for sale on the marketplace at a specified price
(define-public (create-marketplace-listing (asset-identifier uint) (sale-price uint))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (let ((asset-data (try! (verify-and-retrieve-asset asset-identifier))))
            (asserts! (and 
                    (is-eq (get current-owner asset-data) tx-sender)
                    (> sale-price u0)
                    (get is-transferable asset-data))
                ERR-INVALID-PRICE-AMOUNT)
            (map-set active-marketplace-listings
                { asset-identifier: asset-identifier }
                { 
                    listing-owner: tx-sender, 
                    asking-price: sale-price, 
                    listing-block-height: block-height 
                })
            (ok true))))

;; Executes purchase of a listed asset and transfers ownership
(define-public (execute-asset-purchase (asset-identifier uint))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (let
            ((asset-data (try! (verify-and-retrieve-asset asset-identifier)))
             (listing-data (unwrap! (map-get? active-marketplace-listings { asset-identifier: asset-identifier }) ERR-ASSET-NOT-FOUND)))
            (asserts! (and
                    (not (is-eq (get listing-owner listing-data) tx-sender))
                    (get is-transferable asset-data))
                ERR-FORBIDDEN-ACTION)
            (try! (stx-transfer? (get asking-price listing-data) tx-sender (get listing-owner listing-data)))
            (map-set digital-assets
                { asset-identifier: asset-identifier }
                { 
                    current-owner: tx-sender,
                    metadata-location: (get metadata-location asset-data),
                    is-transferable: (get is-transferable asset-data) 
                })
            (map-delete active-marketplace-listings { asset-identifier: asset-identifier })
            (ok true))))

;; Removes an asset from marketplace listings
(define-public (remove-marketplace-listing (asset-identifier uint))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (let ((listing-data (unwrap! (map-get? active-marketplace-listings { asset-identifier: asset-identifier }) ERR-ASSET-NOT-FOUND)))
            (asserts! (is-eq tx-sender (get listing-owner listing-data)) ERR-FORBIDDEN-ACTION)
            (map-delete active-marketplace-listings { asset-identifier: asset-identifier })
            (ok true))))

;; Updates player experience points and level with validation
(define-public (update-player-progression (experience-points uint) (player-level uint))
    (begin
        (asserts! (<= experience-points maximum-experience-points) ERR-INVALID-PARAMETERS)
        (asserts! (<= player-level maximum-player-level) ERR-INVALID-PARAMETERS)
        (map-set player-progression-data
            { player-address: tx-sender }
            { 
                total-experience: experience-points, 
                current-level: player-level 
            })
        (ok true)))

;; Creates a rental agreement for an asset allowing temporary usage rights
(define-public (create-asset-rental 
    (asset-identifier uint) 
    (rental-price-per-block uint) 
    (rental-duration-blocks uint))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-rental-duration rental-duration-blocks) ERR-INVALID-PARAMETERS)
        (asserts! (> rental-price-per-block u0) ERR-INVALID-PRICE-AMOUNT)
        (let 
            ((asset-data (try! (verify-and-retrieve-asset asset-identifier)))
             (existing-rental (map-get? asset-rental-agreements { asset-identifier: asset-identifier })))
            (asserts! (is-eq (get current-owner asset-data) tx-sender) ERR-FORBIDDEN-ACTION)
            (asserts! (get is-transferable asset-data) ERR-FORBIDDEN-ACTION)
            (asserts! (or 
                (is-none existing-rental)
                (has-rental-expired (get rental-end-block (unwrap-panic existing-rental))))
                ERR-ASSET-ALREADY-RENTED)
            (map-set asset-rental-agreements
                { asset-identifier: asset-identifier }
                {
                    asset-owner: tx-sender,
                    current-renter: tx-sender,
                    rental-price-per-block: rental-price-per-block,
                    rental-start-block: u0,
                    rental-end-block: u0,
                    total-rental-paid: u0
                })
            (ok true))))

;; Rents an asset for a specified duration by paying the rental fee
(define-public (rent-asset (asset-identifier uint) (rental-duration-blocks uint))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (asserts! (is-valid-rental-duration rental-duration-blocks) ERR-INVALID-PARAMETERS)
        (let
            ((rental-agreement (unwrap! (map-get? asset-rental-agreements { asset-identifier: asset-identifier }) ERR-RENTAL-NOT-FOUND))
             (total-rental-cost (* (get rental-price-per-block rental-agreement) rental-duration-blocks))
             (rental-end-block (+ block-height rental-duration-blocks)))
            (asserts! (or
                (is-eq (get rental-end-block rental-agreement) u0)
                (has-rental-expired (get rental-end-block rental-agreement)))
                ERR-RENTAL-PERIOD-ACTIVE)
            (asserts! (not (is-eq tx-sender (get asset-owner rental-agreement))) ERR-FORBIDDEN-ACTION)
            (try! (stx-transfer? total-rental-cost tx-sender (get asset-owner rental-agreement)))
            (map-set asset-rental-agreements
                { asset-identifier: asset-identifier }
                {
                    asset-owner: (get asset-owner rental-agreement),
                    current-renter: tx-sender,
                    rental-price-per-block: (get rental-price-per-block rental-agreement),
                    rental-start-block: block-height,
                    rental-end-block: rental-end-block,
                    total-rental-paid: total-rental-cost
                })
            (ok true))))

;; Terminates an active rental agreement early if authorized
(define-public (terminate-asset-rental (asset-identifier uint))
    (begin
        (asserts! (<= asset-identifier (var-get next-asset-identifier)) ERR-INVALID-PARAMETERS)
        (let
            ((rental-agreement (unwrap! (map-get? asset-rental-agreements { asset-identifier: asset-identifier }) ERR-RENTAL-NOT-FOUND)))
            (asserts! (or
                (is-eq tx-sender (get asset-owner rental-agreement))
                (is-eq tx-sender (get current-renter rental-agreement)))
                ERR-FORBIDDEN-ACTION)
            (map-set asset-rental-agreements
                { asset-identifier: asset-identifier }
                {
                    asset-owner: (get asset-owner rental-agreement),
                    current-renter: (get asset-owner rental-agreement),
                    rental-price-per-block: (get rental-price-per-block rental-agreement),
                    rental-start-block: u0,
                    rental-end-block: u0,
                    total-rental-paid: u0
                })
            (ok true))))

;; Creates a new achievement with requirements and rewards
(define-public (create-achievement
    (achievement-name (string-utf8 256))
    (required-level uint)
    (required-experience uint)
    (reward-amount uint))
    (let
        ((new-achievement-id (+ (var-get next-achievement-identifier) u1)))
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-metadata-uri achievement-name) ERR-INVALID-PARAMETERS)
        (asserts! (<= required-level maximum-player-level) ERR-INVALID-PARAMETERS)
        (asserts! (<= required-experience maximum-experience-points) ERR-INVALID-PARAMETERS)
        (asserts! (> reward-amount u0) ERR-INVALID-PARAMETERS)
        (map-set achievement-definitions
            { achievement-identifier: new-achievement-id }
            {
                achievement-name: achievement-name,
                required-level: required-level,
                required-experience: required-experience,
                reward-amount: reward-amount,
                is-active: true
            })
        (var-set next-achievement-identifier new-achievement-id)
        (ok new-achievement-id)))

;; Claims an achievement reward if player meets all requirements
(define-public (claim-achievement-reward (achievement-identifier uint))
    (begin
        (asserts! (<= achievement-identifier (var-get next-achievement-identifier)) ERR-INVALID-PARAMETERS)
        (let
            ((achievement-data (unwrap! (map-get? achievement-definitions { achievement-identifier: achievement-identifier }) ERR-ACHIEVEMENT-NOT-FOUND))
             (player-stats (unwrap! (map-get? player-progression-data { player-address: tx-sender }) ERR-INVALID-PARAMETERS))
             (previous-claim (map-get? player-achievement-claims { player-address: tx-sender, achievement-identifier: achievement-identifier })))
            (asserts! (get is-active achievement-data) ERR-ACHIEVEMENT-NOT-FOUND)
            (asserts! (or
                (is-none previous-claim)
                (not (get has-claimed (unwrap-panic previous-claim))))
                ERR-ACHIEVEMENT-ALREADY-CLAIMED)
            (asserts! (>= (get current-level player-stats) (get required-level achievement-data)) ERR-FORBIDDEN-ACTION)
            (asserts! (>= (get total-experience player-stats) (get required-experience achievement-data)) ERR-FORBIDDEN-ACTION)
            (try! (as-contract (stx-transfer? (get reward-amount achievement-data) tx-sender tx-sender)))
            (map-set player-achievement-claims
                { player-address: tx-sender, achievement-identifier: achievement-identifier }
                {
                    has-claimed: true,
                    claim-block-height: block-height
                })
            (ok true))))

;; Deactivates an achievement to prevent future claims
(define-public (deactivate-achievement (achievement-identifier uint))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= achievement-identifier (var-get next-achievement-identifier)) ERR-INVALID-PARAMETERS)
        (let
            ((achievement-data (unwrap! (map-get? achievement-definitions { achievement-identifier: achievement-identifier }) ERR-ACHIEVEMENT-NOT-FOUND)))
            (map-set achievement-definitions
                { achievement-identifier: achievement-identifier }
                {
                    achievement-name: (get achievement-name achievement-data),
                    required-level: (get required-level achievement-data),
                    required-experience: (get required-experience achievement-data),
                    reward-amount: (get reward-amount achievement-data),
                    is-active: false
                })
            (ok true))))

;; Retrieves complete details of a specific gaming asset
(define-read-only (get-asset-information (asset-identifier uint))
    (if (<= asset-identifier (var-get next-asset-identifier))
        (map-get? digital-assets { asset-identifier: asset-identifier })
        none))

;; Retrieves marketplace listing information for an asset
(define-read-only (get-listing-information (asset-identifier uint))
    (map-get? active-marketplace-listings { asset-identifier: asset-identifier }))

;; Retrieves player progression statistics
(define-read-only (get-player-statistics (player-address principal))
    (map-get? player-progression-data { player-address: player-address }))

;; Retrieves rental agreement details for an asset
(define-read-only (get-rental-information (asset-identifier uint))
    (map-get? asset-rental-agreements { asset-identifier: asset-identifier }))

;; Retrieves achievement definition and requirements
(define-read-only (get-achievement-information (achievement-identifier uint))
    (map-get? achievement-definitions { achievement-identifier: achievement-identifier }))

;; Checks if a player has claimed a specific achievement
(define-read-only (get-achievement-claim-status (player-address principal) (achievement-identifier uint))
    (map-get? player-achievement-claims { player-address: player-address, achievement-identifier: achievement-identifier }))

;; Returns the total count of minted assets
(define-read-only (get-total-minted-assets)
    (var-get next-asset-identifier))

;; Returns the total count of created achievements
(define-read-only (get-total-achievements)
    (var-get next-achievement-identifier))