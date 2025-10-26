;; WorkBridge - Decentralized Work Marketplace on Stacks
;; A trustless protocol connecting employers with contractors using Bitcoin-backed security

;; Constants
(define-constant protocol-owner tx-sender)
(define-constant error-owner-only (err u100))
(define-constant error-does-not-exist (err u101))
(define-constant error-not-authorized (err u102))
(define-constant error-already-registered (err u103))
(define-constant error-invalid-amount (err u104))
(define-constant error-listing-inactive (err u105))
(define-constant error-application-duplicate (err u106))
(define-constant error-insufficient-funds (err u107))

;; Protocol fee (2.5% = 250 basis points)
(define-data-var protocol-fee uint u250)

;; Incremental counters
(define-data-var listing-nonce uint u0)
(define-data-var application-nonce uint u0)

;; Listing state constants
(define-constant STATE-HIRING u1)
(define-constant STATE-CONTRACTED u2)
(define-constant STATE-PAID u3)
(define-constant STATE-CLOSED u4)

;; Data Maps
(define-map listings
  uint
  {
    employer: principal,
    job-title: (string-ascii 100),
    job-requirements: (string-utf8 500),
    budget-allocated: uint,
    funds-locked: uint,
    listing-state: uint,
    hired-contractor: (optional principal),
    posted-block: uint,
    deadline-block: uint
  }
)

(define-map applications
  uint
  {
    listing-id: uint,
    contractor: principal,
    proposal-text: (string-utf8 500),
    bid-amount: uint,
    applied-block: uint
  }
)

(define-map listing-applications
  { listing-id: uint, contractor: principal }
  uint
)

(define-map contractor-records
  principal
  {
    display-name: (string-ascii 50),
    description: (string-utf8 200),
    contracts-fulfilled: uint,
    total-earned: uint,
    rating-value: uint
  }
)

;; Read-only functions
(define-read-only (get-listing (listing-id uint))
  (map-get? listings listing-id)
)

(define-read-only (get-application (application-id uint))
  (map-get? applications application-id)
)

(define-read-only (get-contractor-record (contractor principal))
  (map-get? contractor-records contractor)
)

(define-read-only (get-protocol-fee)
  (var-get protocol-fee)
)

(define-read-only (has-applied (listing-id uint) (contractor principal))
  (is-some (map-get? listing-applications { listing-id: listing-id, contractor: contractor }))
)

(define-read-only (get-chain-height)
  stacks-block-height
)

;; Public functions

;; Create contractor record
(define-public (create-contractor-record (display-name (string-ascii 50)) (description (string-utf8 200)))
  (let
    (
      (record-check (map-get? contractor-records tx-sender))
    )
    (asserts! (is-none record-check) error-already-registered)
    (ok (map-set contractor-records tx-sender {
      display-name: display-name,
      description: description,
      contracts-fulfilled: u0,
      total-earned: u0,
      rating-value: u0
    }))
  )
)

;; Create new listing
(define-public (create-listing 
  (job-title (string-ascii 100))
  (job-requirements (string-utf8 500))
  (budget-allocated uint)
  (deadline-block uint))
  (let
    (
      (listing-id (+ (var-get listing-nonce) u1))
    )
    (asserts! (> budget-allocated u0) error-invalid-amount)
    
    ;; Escrow funds in contract
    (try! (stx-transfer? budget-allocated tx-sender (as-contract tx-sender)))
    
    (map-set listings listing-id {
      employer: tx-sender,
      job-title: job-title,
      job-requirements: job-requirements,
      budget-allocated: budget-allocated,
      funds-locked: budget-allocated,
      listing-state: STATE-HIRING,
      hired-contractor: none,
      posted-block: stacks-block-height,
      deadline-block: deadline-block
    })
    
    (var-set listing-nonce listing-id)
    (ok listing-id)
  )
)

;; Apply to listing
(define-public (apply-to-listing
  (listing-id uint)
  (proposal-text (string-utf8 500))
  (bid-amount uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) error-does-not-exist))
      (application-id (+ (var-get application-nonce) u1))
    )
    (asserts! (is-eq (get listing-state listing) STATE-HIRING) error-listing-inactive)
    (asserts! (not (has-applied listing-id tx-sender)) error-application-duplicate)
    (asserts! (<= bid-amount (get budget-allocated listing)) error-invalid-amount)
    
    (map-set applications application-id {
      listing-id: listing-id,
      contractor: tx-sender,
      proposal-text: proposal-text,
      bid-amount: bid-amount,
      applied-block: stacks-block-height
    })
    
    (map-set listing-applications 
      { listing-id: listing-id, contractor: tx-sender }
      application-id
    )
    
    (var-set application-nonce application-id)
    (ok application-id)
  )
)

;; Hire contractor
(define-public (hire-contractor (listing-id uint) (contractor principal))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) error-does-not-exist))
    )
    (asserts! (is-eq tx-sender (get employer listing)) error-not-authorized)
    (asserts! (is-eq (get listing-state listing) STATE-HIRING) error-listing-inactive)
    (asserts! (has-applied listing-id contractor) error-does-not-exist)
    
    (map-set listings listing-id (merge listing {
      listing-state: STATE-CONTRACTED,
      hired-contractor: (some contractor)
    }))
    
    (ok true)
  )
)

;; Release payment to contractor
(define-public (release-payment (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) error-does-not-exist))
      (contractor (unwrap! (get hired-contractor listing) error-does-not-exist))
      (locked-total (get funds-locked listing))
      (fee-amount (/ (* locked-total (var-get protocol-fee)) u10000))
      (contractor-payment (- locked-total fee-amount))
      (contractor-data (default-to 
        { display-name: "", description: u"", contracts-fulfilled: u0, total-earned: u0, rating-value: u0 }
        (map-get? contractor-records contractor)))
    )
    (asserts! (is-eq tx-sender (get employer listing)) error-not-authorized)
    (asserts! (is-eq (get listing-state listing) STATE-CONTRACTED) error-listing-inactive)
    
    ;; Transfer to contractor
    (try! (as-contract (stx-transfer? contractor-payment tx-sender contractor)))
    
    ;; Transfer fee to protocol owner
    (try! (as-contract (stx-transfer? fee-amount tx-sender protocol-owner)))
    
    ;; Update listing state
    (map-set listings listing-id (merge listing { listing-state: STATE-PAID }))
    
    ;; Update contractor stats
    (map-set contractor-records contractor (merge contractor-data {
      contracts-fulfilled: (+ (get contracts-fulfilled contractor-data) u1),
      total-earned: (+ (get total-earned contractor-data) contractor-payment)
    }))
    
    (ok true)
  )
)

;; Close listing and refund
(define-public (close-listing (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings listing-id) error-does-not-exist))
      (refund-total (get funds-locked listing))
    )
    (asserts! (is-eq tx-sender (get employer listing)) error-not-authorized)
    (asserts! (is-eq (get listing-state listing) STATE-HIRING) error-listing-inactive)
    
    ;; Refund employer
    (try! (as-contract (stx-transfer? refund-total tx-sender (get employer listing))))
    
    ;; Update listing state
    (map-set listings listing-id (merge listing { 
      listing-state: STATE-CLOSED,
      funds-locked: u0
    }))
    
    (ok true)
  )
)

;; Admin: Update protocol fee
(define-public (update-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender protocol-owner) error-owner-only)
    (asserts! (<= new-fee u1000) error-invalid-amount) ;; Max 10%
    (var-set protocol-fee new-fee)
    (ok true)
  )
)