;; Traffic Data Monetization Platform
;; Enables data providers to sell traffic data and buyers to purchase access

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-invalid-duration (err u107))
(define-constant err-invalid-input (err u108))

;; Data Variables
(define-data-var platform-fee-percent uint u5)
(define-data-var min-data-price uint u1000000)
(define-data-var max-data-price uint u1000000000000)
(define-data-var total-datasets uint u0)
(define-data-var total-revenue uint u0)
(define-data-var max-duration-blocks uint u52560)

;; Data Maps
(define-map datasets
  { dataset-id: uint }
  {
    provider: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    price: uint,
    location: (string-ascii 50),
    data-hash: (string-ascii 64),
    timestamp: uint,
    active: bool,
    total-sales: uint
  }
)

(define-map data-access
  { buyer: principal, dataset-id: uint }
  {
    purchased-at: uint,
    access-duration: uint,
    expires-at: uint,
    price-paid: uint
  }
)

(define-map provider-stats
  { provider: principal }
  {
    total-datasets: uint,
    total-earnings: uint,
    reputation-score: uint
  }
)

(define-map buyer-stats
  { buyer: principal }
  {
    total-purchases: uint,
    total-spent: uint
  }
)

;; Private validation functions
(define-private (is-valid-price (price uint))
  (and (>= price (var-get min-data-price)) 
       (<= price (var-get max-data-price)))
)

(define-private (is-valid-duration (duration uint))
  (and (> duration u0) 
       (<= duration (var-get max-duration-blocks)))
)

(define-private (is-valid-dataset-id (dataset-id uint))
  (and (> dataset-id u0) 
       (<= dataset-id (var-get total-datasets)))
)

(define-private (is-valid-string (str (string-ascii 100)))
  (> (len str) u0)
)

;; Read-only functions
(define-read-only (get-dataset (dataset-id uint))
  (map-get? datasets { dataset-id: dataset-id })
)

(define-read-only (get-access (buyer principal) (dataset-id uint))
  (map-get? data-access { buyer: buyer, dataset-id: dataset-id })
)

(define-read-only (check-access (buyer principal) (dataset-id uint))
  (match (map-get? data-access { buyer: buyer, dataset-id: dataset-id })
    access (ok (> (get expires-at access) block-height))
    (ok false)
  )
)

(define-read-only (get-provider-stats (provider principal))
  (default-to 
    { total-datasets: u0, total-earnings: u0, reputation-score: u0 }
    (map-get? provider-stats { provider: provider })
  )
)

(define-read-only (get-buyer-stats (buyer principal))
  (default-to 
    { total-purchases: u0, total-spent: u0 }
    (map-get? buyer-stats { buyer: buyer })
  )
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percent)
)

(define-read-only (get-total-datasets)
  (var-get total-datasets)
)

(define-read-only (calculate-fees (price uint))
  (let (
    (platform-fee (/ (* price (var-get platform-fee-percent)) u100))
    (provider-amount (- price platform-fee))
  )
    { platform-fee: platform-fee, provider-amount: provider-amount }
  )
)

(define-read-only (get-config)
  {
    platform-fee: (var-get platform-fee-percent),
    min-price: (var-get min-data-price),
    max-price: (var-get max-data-price),
    max-duration: (var-get max-duration-blocks),
    total-datasets: (var-get total-datasets),
    total-revenue: (var-get total-revenue)
  }
)

;; Public functions
(define-public (register-dataset 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (location (string-ascii 50))
  (data-hash (string-ascii 64))
)
  (let (
    (dataset-id (+ (var-get total-datasets) u1))
    (provider tx-sender)
    (validated-title title)
    (validated-desc description)
    (validated-loc location)
    (validated-hash data-hash)
    (validated-price price)
  )
    (asserts! (is-valid-string title) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> (len location) u0) err-invalid-input)
    (asserts! (is-eq (len data-hash) u64) err-invalid-input)
    (asserts! (is-valid-price validated-price) err-invalid-price)
    
    (map-set datasets
      { dataset-id: dataset-id }
      {
        provider: provider,
        title: validated-title,
        description: validated-desc,
        price: validated-price,
        location: validated-loc,
        data-hash: validated-hash,
        timestamp: block-height,
        active: true,
        total-sales: u0
      }
    )
    
    (map-set provider-stats
      { provider: provider }
      (let ((stats (get-provider-stats provider)))
        (merge stats { total-datasets: (+ (get total-datasets stats) u1) })
      )
    )
    
    (var-set total-datasets dataset-id)
    (ok dataset-id)
  )
)

(define-public (purchase-access (dataset-id uint) (duration-blocks uint))
  (let (
    (validated-id dataset-id)
    (validated-duration duration-blocks)
    (dataset (unwrap! (map-get? datasets { dataset-id: validated-id }) err-not-found))
    (buyer tx-sender)
    (price (get price dataset))
    (provider (get provider dataset))
    (fees (calculate-fees price))
    (platform-fee (get platform-fee fees))
    (provider-amount (get provider-amount fees))
    (expires-at (+ block-height validated-duration))
  )
    (asserts! (is-valid-dataset-id validated-id) err-invalid-input)
    (asserts! (is-valid-duration validated-duration) err-invalid-duration)
    (asserts! (get active dataset) err-not-found)
    (asserts! (not (is-eq buyer provider)) err-unauthorized)
    
    (try! (stx-transfer? provider-amount buyer provider))
    (try! (stx-transfer? platform-fee buyer contract-owner))
    
    (map-set data-access
      { buyer: buyer, dataset-id: validated-id }
      {
        purchased-at: block-height,
        access-duration: validated-duration,
        expires-at: expires-at,
        price-paid: price
      }
    )
    
    (map-set datasets
      { dataset-id: validated-id }
      (merge dataset { total-sales: (+ (get total-sales dataset) u1) })
    )
    
    (map-set provider-stats
      { provider: provider }
      (let ((stats (get-provider-stats provider)))
        (merge stats { 
          total-earnings: (+ (get total-earnings stats) provider-amount),
          reputation-score: (+ (get reputation-score stats) u1)
        })
      )
    )
    
    (map-set buyer-stats
      { buyer: buyer }
      (let ((stats (get-buyer-stats buyer)))
        (merge stats { 
          total-purchases: (+ (get total-purchases stats) u1),
          total-spent: (+ (get total-spent stats) price)
        })
      )
    )
    
    (var-set total-revenue (+ (var-get total-revenue) price))
    (ok true)
  )
)

(define-public (update-dataset-price (dataset-id uint) (new-price uint))
  (let (
    (validated-id dataset-id)
    (validated-price new-price)
    (dataset (unwrap! (map-get? datasets { dataset-id: validated-id }) err-not-found))
  )
    (asserts! (is-valid-dataset-id validated-id) err-invalid-input)
    (asserts! (is-eq tx-sender (get provider dataset)) err-unauthorized)
    (asserts! (is-valid-price validated-price) err-invalid-price)
    
    (map-set datasets
      { dataset-id: validated-id }
      (merge dataset { price: validated-price })
    )
    (ok true)
  )
)

(define-public (toggle-dataset-status (dataset-id uint))
  (let (
    (validated-id dataset-id)
    (dataset (unwrap! (map-get? datasets { dataset-id: validated-id }) err-not-found))
  )
    (asserts! (is-valid-dataset-id validated-id) err-invalid-input)
    (asserts! (is-eq tx-sender (get provider dataset)) err-unauthorized)
    
    (map-set datasets
      { dataset-id: validated-id }
      (merge dataset { active: (not (get active dataset)) })
    )
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-price)
    (var-set platform-fee-percent new-fee)
    (ok true)
  )
)

(define-public (set-min-price (new-min uint))
  (let ((validated-min new-min))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> validated-min u0) err-invalid-price)
    (asserts! (< validated-min (var-get max-data-price)) err-invalid-price)
    (var-set min-data-price validated-min)
    (ok true)
  )
)

(define-public (set-max-duration (new-max uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-max u0) err-invalid-duration)
    (var-set max-duration-blocks new-max)
    (ok true)
  )
)