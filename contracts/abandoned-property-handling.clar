;; Abandoned Property Handling Contract
;; Manages auctions of abandoned storage unit contents

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-PROPERTY-NOT-FOUND (err u501))
(define-constant ERR-AUCTION-NOT-FOUND (err u502))
(define-constant ERR-INVALID-INPUT (err u503))
(define-constant ERR-AUCTION-ACTIVE (err u504))
(define-constant ERR-AUCTION-ENDED (err u505))
(define-constant ERR-BID-TOO-LOW (err u506))
(define-constant ERR-INSUFFICIENT-FUNDS (err u507))

;; Data Variables
(define-data-var next-property-id uint u1)
(define-data-var next-auction-id uint u1)
(define-data-var abandonment-period uint u2160) ;; 90 days in hours
(define-data-var auction-duration uint u168) ;; 7 days in hours

;; Data Maps
(define-map abandoned-properties
  { property-id: uint }
  {
    facility-id: uint,
    unit-number: (string-ascii 20),
    tenant-name: (string-ascii 100),
    last-payment: uint,
    abandonment-date: uint,
    estimated-value: uint,
    inventory: (string-ascii 1000),
    status: (string-ascii 20),
    legal-notices-sent: uint
  }
)

(define-map property-auctions
  { auction-id: uint }
  {
    property-id: uint,
    start-time: uint,
    end-time: uint,
    starting-bid: uint,
    current-bid: uint,
    highest-bidder: (optional principal),
    status: (string-ascii 20),
    auctioneer: principal,
    terms: (string-ascii 500)
  }
)

(define-map auction-bids
  { auction-id: uint, bidder: principal }
  {
    bid-amount: uint,
    bid-time: uint,
    status: (string-ascii 20)
  }
)

(define-map facility-properties
  { facility-id: uint }
  { property-ids: (list 100 uint) }
)

(define-map auction-proceeds
  { auction-id: uint }
  {
    total-proceeds: uint,
    facility-share: uint,
    legal-fees: uint,
    auction-fees: uint,
    tenant-refund: uint,
    distributed: bool
  }
)

(define-map authorized-auctioneers
  { auctioneer: principal }
  {
    authorized: bool,
    license-number: (string-ascii 50),
    bond-amount: uint,
    expiry-date: uint
  }
)

;; Public Functions

;; Report abandoned property
(define-public (report-abandoned-property
  (facility-id uint)
  (unit-number (string-ascii 20))
  (tenant-name (string-ascii 100))
  (last-payment-days-ago uint)
  (estimated-value uint)
  (inventory (string-ascii 1000)))
  (let
    (
      (property-id (var-get next-property-id))
      (last-payment-block (- block-height (* last-payment-days-ago u24)))
      (abandonment-block (+ last-payment-block (var-get abandonment-period)))
    )
    (asserts! (> facility-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len unit-number) u0) ERR-INVALID-INPUT)
    (asserts! (> (len tenant-name) u0) ERR-INVALID-INPUT)
    (asserts! (>= last-payment-days-ago u90) ERR-INVALID-INPUT) ;; Must be at least 90 days

    ;; Create property record
    (map-set abandoned-properties
      { property-id: property-id }
      {
        facility-id: facility-id,
        unit-number: unit-number,
        tenant-name: tenant-name,
        last-payment: last-payment-block,
        abandonment-date: abandonment-block,
        estimated-value: estimated-value,
        inventory: inventory,
        status: "reported",
        legal-notices-sent: u0
      }
    )

    ;; Update facility property list
    (let
      (
        (current-properties (default-to (list) (get property-ids (map-get? facility-properties { facility-id: facility-id }))))
        (updated-properties (unwrap! (as-max-len? (append current-properties property-id) u100) ERR-INVALID-INPUT))
      )
      (map-set facility-properties
        { facility-id: facility-id }
        { property-ids: updated-properties }
      )
    )

    ;; Increment property ID counter
    (var-set next-property-id (+ property-id u1))

    (ok property-id)
  )
)

;; Update legal notice status
(define-public (update-legal-notices (property-id uint) (notices-sent uint))
  (let
    (
      (property (unwrap! (map-get? abandoned-properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
    )
    (asserts! (> notices-sent u0) ERR-INVALID-INPUT)
    (asserts! (<= notices-sent u3) ERR-INVALID-INPUT) ;; Maximum 3 notices

    (map-set abandoned-properties
      { property-id: property-id }
      (merge property {
        legal-notices-sent: notices-sent,
        status: (if (>= notices-sent u3) "ready-for-auction" "pending-notices")
      })
    )

    (ok true)
  )
)

;; Schedule auction
(define-public (schedule-auction
  (property-id uint)
  (starting-bid uint)
  (terms (string-ascii 500)))
  (let
    (
      (property (unwrap! (map-get? abandoned-properties { property-id: property-id }) ERR-PROPERTY-NOT-FOUND))
      (auction-id (var-get next-auction-id))
      (start-time block-height)
      (end-time (+ start-time (var-get auction-duration)))
    )
    (asserts! (is-authorized-auctioneer tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status property) "ready-for-auction") ERR-INVALID-INPUT)
    (asserts! (> starting-bid u0) ERR-INVALID-INPUT)
    (asserts! (>= (get legal-notices-sent property) u3) ERR-INVALID-INPUT)

    ;; Create auction record
    (map-set property-auctions
      { auction-id: auction-id }
      {
        property-id: property-id,
        start-time: start-time,
        end-time: end-time,
        starting-bid: starting-bid,
        current-bid: starting-bid,
        highest-bidder: none,
        status: "active",
        auctioneer: tx-sender,
        terms: terms
      }
    )

    ;; Update property status
    (map-set abandoned-properties
      { property-id: property-id }
      (merge property { status: "at-auction" })
    )

    ;; Increment auction ID counter
    (var-set next-auction-id (+ auction-id u1))

    (ok auction-id)
  )
)

;; Place bid on auction
(define-public (place-bid (auction-id uint) (bid-amount uint))
  (let
    (
      (auction (unwrap! (map-get? property-auctions { auction-id: auction-id }) ERR-AUCTION-NOT-FOUND))
    )
    (asserts! (is-eq (get status auction) "active") ERR-AUCTION-ENDED)
    (asserts! (> (get end-time auction) block-height) ERR-AUCTION-ENDED)
    (asserts! (> bid-amount (get current-bid auction)) ERR-BID-TOO-LOW)

    ;; Check if bidder has sufficient funds (simplified check)
    (asserts! (>= (stx-get-balance tx-sender) bid-amount) ERR-INSUFFICIENT-FUNDS)

    ;; Record bid
    (map-set auction-bids
      { auction-id: auction-id, bidder: tx-sender }
      {
        bid-amount: bid-amount,
        bid-time: block-height,
        status: "active"
      }
    )

    ;; Update auction with new highest bid
    (map-set property-auctions
      { auction-id: auction-id }
      (merge auction {
        current-bid: bid-amount,
        highest-bidder: (some tx-sender)
      })
    )

    (ok true)
  )
)

;; End auction
(define-public (end-auction (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? property-auctions { auction-id: auction-id }) ERR-AUCTION-NOT-FOUND))
      (property (unwrap! (map-get? abandoned-properties { property-id: (get property-id auction) }) ERR-PROPERTY-NOT-FOUND))
    )
    (asserts! (is-eq (get auctioneer auction) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status auction) "active") ERR-INVALID-INPUT)
    (asserts! (<= (get end-time auction) block-height) ERR-AUCTION-ACTIVE)

    ;; Update auction status
    (map-set property-auctions
      { auction-id: auction-id }
      (merge auction { status: "ended" })
    )

    ;; Update property status
    (let
      (
        (final-status (if (is-some (get highest-bidder auction)) "sold" "unsold"))
      )
      (map-set abandoned-properties
        { property-id: (get property-id auction) }
        (merge property { status: final-status })
      )
    )

    ;; If there was a winning bid, process payment
    (match (get highest-bidder auction)
      winner (try! (process-auction-payment auction-id winner (get current-bid auction)))
      true
    )

    (ok true)
  )
)

;; Distribute auction proceeds
(define-public (distribute-proceeds (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? property-auctions { auction-id: auction-id }) ERR-AUCTION-NOT-FOUND))
      (proceeds-info (unwrap! (map-get? auction-proceeds { auction-id: auction-id }) ERR-INVALID-INPUT))
    )
    (asserts! (is-eq (get auctioneer auction) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status auction) "ended") ERR-INVALID-INPUT)
    (asserts! (not (get distributed proceeds-info)) ERR-INVALID-INPUT)

    ;; Mark as distributed
    (map-set auction-proceeds
      { auction-id: auction-id }
      (merge proceeds-info { distributed: true })
    )

    (ok true)
  )
)

;; Authorize auctioneer
(define-public (authorize-auctioneer
  (auctioneer principal)
  (license-number (string-ascii 50))
  (bond-amount uint)
  (expiry-days uint))
  (let
    (
      (expiry-date (+ block-height (* expiry-days u24)))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> (len license-number) u0) ERR-INVALID-INPUT)
    (asserts! (> bond-amount u0) ERR-INVALID-INPUT)

    (map-set authorized-auctioneers
      { auctioneer: auctioneer }
      {
        authorized: true,
        license-number: license-number,
        bond-amount: bond-amount,
        expiry-date: expiry-date
      }
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get property details
(define-read-only (get-property (property-id uint))
  (map-get? abandoned-properties { property-id: property-id })
)

;; Get auction details
(define-read-only (get-auction (auction-id uint))
  (map-get? property-auctions { auction-id: auction-id })
)

;; Get bid information
(define-read-only (get-bid (auction-id uint) (bidder principal))
  (map-get? auction-bids { auction-id: auction-id, bidder: bidder })
)

;; Get facility properties
(define-read-only (get-facility-properties (facility-id uint))
  (map-get? facility-properties { facility-id: facility-id })
)

;; Check if auctioneer is authorized
(define-read-only (is-authorized-auctioneer (auctioneer principal))
  (match (map-get? authorized-auctioneers { auctioneer: auctioneer })
    auctioneer-data (and
      (get authorized auctioneer-data)
      (> (get expiry-date auctioneer-data) block-height)
    )
    false
  )
)

;; Get auction proceeds information
(define-read-only (get-auction-proceeds (auction-id uint))
  (map-get? auction-proceeds { auction-id: auction-id })
)

;; Check if property is ready for auction
(define-read-only (is-ready-for-auction (property-id uint))
  (match (map-get? abandoned-properties { property-id: property-id })
    property (and
      (is-eq (get status property) "ready-for-auction")
      (>= (get legal-notices-sent property) u3)
      (>= block-height (get abandonment-date property))
    )
    false
  )
)

;; Get active auctions count
(define-read-only (get-active-auctions-count)
  (var-get next-auction-id)
)

;; Private Functions

;; Process auction payment
(define-private (process-auction-payment (auction-id uint) (winner principal) (amount uint))
  (let
    (
      (facility-share (/ (* amount u70) u100)) ;; 70% to facility
      (legal-fees (/ (* amount u10) u100)) ;; 10% for legal fees
      (auction-fees (/ (* amount u15) u100)) ;; 15% for auction fees
      (tenant-refund (/ (* amount u5) u100)) ;; 5% potential tenant refund
    )
    ;; Transfer payment from winner
    (try! (stx-transfer? amount winner CONTRACT-OWNER))

    ;; Record proceeds distribution
    (map-set auction-proceeds
      { auction-id: auction-id }
      {
        total-proceeds: amount,
        facility-share: facility-share,
        legal-fees: legal-fees,
        auction-fees: auction-fees,
        tenant-refund: tenant-refund,
        distributed: false
      }
    )

    (ok true)
  )
)

;; Admin Functions

;; Set abandonment period
(define-public (set-abandonment-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-period u0) ERR-INVALID-INPUT)
    (var-set abandonment-period new-period)
    (ok true)
  )
)

;; Set auction duration
(define-public (set-auction-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-duration u0) ERR-INVALID-INPUT)
    (var-set auction-duration new-duration)
    (ok true)
  )
)
