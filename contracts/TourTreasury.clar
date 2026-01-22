;; TourTreasury - Decentralized Concert Tour Funding Contract
;; Fans pre-purchase tickets, artists get upfront capital with guaranteed audience

(define-constant MAX-UINT u340282366920938463463374607431768211455)

;; Error codes
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-CAMPAIGN u402)
(define-constant ERR-CAMPAIGN-INACTIVE u403)
(define-constant ERR-INSUFFICIENT-FUNDS u404)
(define-constant ERR-CAMPAIGN-ENDED u405)
(define-constant ERR-INVALID-AMOUNT u406)

;; Campaign states
(define-constant STATE-PENDING u0)
(define-constant STATE-ACTIVE u1)
(define-constant STATE-FUNDED u2)
(define-constant STATE-COMPLETED u3)

;; Data structures
(define-map campaigns
  { campaign-id: uint }
  {
    artist: principal,
    tour-name: (string-utf8 256),
    target-funds: uint,
    funding-deadline: uint,
    state: uint,
    total-raised: uint,
    ticket-price: uint,
    max-tickets: uint,
    tickets-sold: uint,
    created-at: uint
  }
)

(define-map fan-purchases
  { campaign-id: uint, fan: principal }
  { tickets: uint, amount-paid: uint }
)

(define-map campaign-balances
  { campaign-id: uint }
  { balance: uint }
)

(define-data-var next-campaign-id uint u1)

;; Create a new tour funding campaign
(define-public (create-campaign
  (tour-name (string-utf8 256))
  (target-funds uint)
  (funding-deadline uint)
  (ticket-price uint)
  (max-tickets uint))
  (let ((campaign-id (var-get next-campaign-id)))
    (asserts! (> target-funds u0) (err ERR-INVALID-AMOUNT))
    (asserts! (> ticket-price u0) (err ERR-INVALID-AMOUNT))
    (asserts! (> max-tickets u0) (err ERR-INVALID-AMOUNT))
    (asserts! (> funding-deadline block-height) (err ERR-INVALID-AMOUNT))

    (map-set campaigns
      { campaign-id: campaign-id }
      {
        artist: tx-sender,
        tour-name: tour-name,
        target-funds: target-funds,
        funding-deadline: funding-deadline,
        state: STATE-PENDING,
        total-raised: u0,
        ticket-price: ticket-price,
        max-tickets: max-tickets,
        tickets-sold: u0,
        created-at: block-height
      }
    )

    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: u0 }
    )

    (var-set next-campaign-id (+ campaign-id u1))
    (ok campaign-id)
  )
)

;; Purchase tickets for a campaign
(define-public (purchase-tickets
  (campaign-id uint)
  (num-tickets uint))
  (let (
    (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (err ERR-INVALID-CAMPAIGN)))
    (amount-to-pay (* num-tickets (get ticket-price campaign)))
    (new-tickets-sold (+ (get tickets-sold campaign) num-tickets))
    (new-total-raised (+ (get total-raised campaign) amount-to-pay))
    (current-balance (get balance (unwrap! (map-get? campaign-balances { campaign-id: campaign-id }) (err ERR-INVALID-CAMPAIGN))))
    (new-balance (+ current-balance amount-to-pay))
    (new-state (if (>= new-total-raised (get target-funds campaign)) STATE-FUNDED STATE-ACTIVE))
  )
    (asserts! (is-eq (get state campaign) STATE-ACTIVE) (err ERR-CAMPAIGN-INACTIVE))
    (asserts! (<= new-tickets-sold (get max-tickets campaign)) (err ERR-INVALID-AMOUNT))
    (asserts! (< block-height (get funding-deadline campaign)) (err ERR-CAMPAIGN-ENDED))
    (asserts! (> num-tickets u0) (err ERR-INVALID-AMOUNT))

    (try! (stx-transfer? amount-to-pay tx-sender (as-contract tx-sender)))

    (match (map-get? fan-purchases { campaign-id: campaign-id, fan: tx-sender })
      existing-purchase (map-set fan-purchases
        { campaign-id: campaign-id, fan: tx-sender }
        {
          tickets: (+ (get tickets existing-purchase) num-tickets),
          amount-paid: (+ (get amount-paid existing-purchase) amount-to-pay)
        }
      )
      (map-set fan-purchases
        { campaign-id: campaign-id, fan: tx-sender }
        { tickets: num-tickets, amount-paid: amount-to-pay }
      )
    )

    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign
        {
          total-raised: new-total-raised,
          tickets-sold: new-tickets-sold,
          state: new-state
        }
      )
    )

    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: new-balance }
    )

    (ok new-total-raised)
  )
)

;; Activate a campaign
(define-public (activate-campaign (campaign-id uint))
  (let ((campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (err ERR-INVALID-CAMPAIGN))))
    (asserts! (is-eq (get artist campaign) tx-sender) (err ERR-UNAUTHORIZED))
    (asserts! (is-eq (get state campaign) STATE-PENDING) (err ERR-INVALID-CAMPAIGN))

    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { state: STATE-ACTIVE })
    )
    (ok true)
  )
)

;; Claim funds - artist withdraws after target reached
(define-public (claim-funds (campaign-id uint))
  (let (
    (campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (err ERR-INVALID-CAMPAIGN)))
    (balance (unwrap! (map-get? campaign-balances { campaign-id: campaign-id }) (err ERR-INVALID-CAMPAIGN)))
  )
    (asserts! (is-eq (get artist campaign) tx-sender) (err ERR-UNAUTHORIZED))
    (asserts! (>= (get total-raised campaign) (get target-funds campaign)) (err ERR-INSUFFICIENT-FUNDS))
    (asserts! (or (is-eq (get state campaign) STATE-FUNDED) (is-eq (get state campaign) STATE-COMPLETED)) (err ERR-INVALID-CAMPAIGN))

    (try! (as-contract (stx-transfer? (get balance balance) tx-sender (get artist campaign))))

    (map-set campaign-balances
      { campaign-id: campaign-id }
      { balance: u0 }
    )

    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { state: STATE-COMPLETED })
    )

    (ok (get balance balance))
  )
)

;; Complete a campaign
(define-public (complete-campaign (campaign-id uint))
  (let ((campaign (unwrap! (map-get? campaigns { campaign-id: campaign-id }) (err ERR-INVALID-CAMPAIGN))))
    (asserts! (is-eq (get artist campaign) tx-sender) (err ERR-UNAUTHORIZED))
    (asserts! (or (is-eq (get state campaign) STATE-ACTIVE) (is-eq (get state campaign) STATE-FUNDED)) (err ERR-INVALID-CAMPAIGN))

    (map-set campaigns
      { campaign-id: campaign-id }
      (merge campaign { state: STATE-COMPLETED })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns { campaign-id: campaign-id })
)

;; Get fan purchase details
(define-read-only (get-fan-purchase (campaign-id uint) (fan principal))
  (map-get? fan-purchases { campaign-id: campaign-id, fan: fan })
)

;; Get campaign balance
(define-read-only (get-campaign-balance (campaign-id uint))
  (map-get? campaign-balances { campaign-id: campaign-id })
)

;; Get next campaign ID
(define-read-only (get-next-campaign-id)
  (var-get next-campaign-id)
)

;; Check if campaign is active
(define-read-only (is-campaign-active (campaign-id uint))
  (let ((campaign (map-get? campaigns { campaign-id: campaign-id })))
    (match campaign
      c (ok (is-eq (get state c) STATE-ACTIVE))
      (err ERR-INVALID-CAMPAIGN)
    )
  )
)

;; Get campaign funding progress
(define-read-only (get-funding-progress (campaign-id uint))
  (let ((campaign (map-get? campaigns { campaign-id: campaign-id })))
    (match campaign
      c (ok { raised: (get total-raised c), target: (get target-funds c), tickets-sold: (get tickets-sold c), max-tickets: (get max-tickets c) })
      (err ERR-INVALID-CAMPAIGN)
    )
  )
)
