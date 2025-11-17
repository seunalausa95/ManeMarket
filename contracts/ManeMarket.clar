;; ManeMarket Smart Contract - Decentralized Hair Product Marketplace
;; With Authenticity Verification and Bulk Purchasing DAOs

;; Define error codes
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-INVALID-PRODUCT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-PRODUCT-NOT-FOUND (err u103))
(define-constant ERR-UNAUTHORIZED (err u104))
(define-constant ERR-DAO-NOT-FOUND (err u105))
(define-constant ERR-INVALID-QUANTITY (err u106))
(define-constant ERR-PRODUCT-NOT-VERIFIED (err u107))

;; Contract owner
(define-data-var contract-owner principal tx-sender)
(define-data-var platform-fee-percent uint u5)
(define-data-var next-product-id uint u1)
(define-data-var next-dao-id uint u1)

;; Product data structure
(define-map products
  { product-id: uint }
  {
    seller: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    price-per-unit: uint,
    quantity-available: uint,
    is-verified: bool,
    created-at: uint,
    metadata-uri: (string-ascii 256)
  }
)

;; Seller reputation tracking
(define-map seller-reputation
  { seller: principal }
  {
    total-sales: uint,
    verified-products: uint,
    total-revenue: uint
  }
)

;; DAO data structure
(define-map daos
  { dao-id: uint }
  {
    creator: principal,
    name: (string-ascii 64),
    target-product-id: uint,
    target-quantity: uint,
    current-funds: uint,
    member-count: uint,
    is-executed: bool,
    created-at: uint
  }
)

;; DAO member contributions
(define-map dao-members
  { dao-id: uint, member: principal }
  {
    contribution: uint,
    member-target-quantity: uint
  }
)

;; Purchase history
(define-map purchases
  { buyer: principal, purchase-id: uint }
  {
    product-id: uint,
    quantity: uint,
    total-price: uint,
    seller: principal,
    timestamp: uint
  }
)

;; Purchase counter per buyer
(define-map purchase-count
  { buyer: principal }
  { count: uint }
)

;; List a product on the marketplace
(define-public (list-product
  (name (string-ascii 64))
  (description (string-ascii 256))
  (price-per-unit uint)
  (initial-quantity uint)
  (metadata-uri (string-ascii 256))
)
  (let
    (
      ;; Validate all inputs with assertions before map operations
      (product-id (var-get next-product-id))
    )
    ;; Validate string inputs are not empty
    (asserts! (> (len name) u0) ERR-INVALID-PRODUCT)
    (asserts! (> (len description) u0) ERR-INVALID-PRODUCT)
    (asserts! (> (len metadata-uri) u0) ERR-INVALID-PRODUCT)
    ;; Validate numeric inputs are positive
    (asserts! (> price-per-unit u0) ERR-INVALID-QUANTITY)
    (asserts! (> initial-quantity u0) ERR-INVALID-QUANTITY)

    (map-set products
      { product-id: product-id }
      {
        seller: tx-sender,
        name: name,
        description: description,
        price-per-unit: price-per-unit,
        quantity-available: initial-quantity,
        is-verified: false,
        created-at: block-height,
        metadata-uri: metadata-uri
      }
    )
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Verify a product (owner only)
(define-public (verify-product (product-id uint))
  (begin
    (asserts! (> product-id u0) ERR-INVALID-PRODUCT)
    (let
      (
        (product (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      )
      (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
      (map-set products
        { product-id: product-id }
        (merge product { is-verified: true })
      )
      (ok true)
    )
  )
)

;; Update product quantity
(define-public (update-product-quantity (product-id uint) (new-quantity uint))
  (begin
    (asserts! (> product-id u0) ERR-INVALID-PRODUCT)
    (asserts! (> new-quantity u0) ERR-INVALID-QUANTITY)
    (let
      (
        (product (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      )
      (asserts! (is-eq tx-sender (get seller product)) ERR-UNAUTHORIZED)
      (map-set products
        { product-id: product-id }
        (merge product { quantity-available: new-quantity })
      )
      (ok true)
    )
  )
)

;; Buy a product directly from marketplace
(define-public (buy-product (product-id uint) (quantity uint))
  (begin
    (asserts! (> product-id u0) ERR-INVALID-PRODUCT)
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (let
      (
        (product (unwrap! (map-get? products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
        (total-price (* (get price-per-unit product) quantity))
        (platform-fee (/ (* total-price (var-get platform-fee-percent)) u100))
        (seller-revenue (- total-price platform-fee))
        (current-purchases (default-to { count: u0 } (map-get? purchase-count { buyer: tx-sender })))
        (purchase-id (+ (get count current-purchases) u1))
      )
      (asserts! (get is-verified product) ERR-PRODUCT-NOT-VERIFIED)
      (asserts! (>= (get quantity-available product) quantity) ERR-INSUFFICIENT-BALANCE)
      (map-set products
        { product-id: product-id }
        (merge product { quantity-available: (- (get quantity-available product) quantity) })
      )
      (map-set purchases
        { buyer: tx-sender, purchase-id: purchase-id }
        {
          product-id: product-id,
          quantity: quantity,
          total-price: total-price,
          seller: (get seller product),
          timestamp: block-height
        }
      )
      (map-set purchase-count
        { buyer: tx-sender }
        { count: purchase-id }
      )
      (let
        (
          (current-seller-rep (default-to { total-sales: u0, verified-products: u0, total-revenue: u0 } (map-get? seller-reputation { seller: (get seller product) })))
        )
        (map-set seller-reputation
          { seller: (get seller product) }
          {
            total-sales: (+ (get total-sales current-seller-rep) quantity),
            verified-products: (get verified-products current-seller-rep),
            total-revenue: (+ (get total-revenue current-seller-rep) seller-revenue)
          }
        )
      )
      (ok { purchase-id: purchase-id, total-price: total-price })
    )
  )
)

;; Create a DAO for bulk purchasing
(define-public (create-dao
  (dao-name (string-ascii 64))
  (target-product-id uint)
  (target-quantity uint)
)
  (let
    (
      ;; Validate all inputs before map operations
      (product (unwrap! (map-get? products { product-id: target-product-id }) ERR-PRODUCT-NOT-FOUND))
      (dao-id (var-get next-dao-id))
    )
    ;; Validate string input not empty
    (asserts! (> (len dao-name) u0) ERR-INVALID-PRODUCT)
    ;; Validate numeric inputs are positive
    (asserts! (> target-quantity u0) ERR-INVALID-QUANTITY)

    (map-set daos
      { dao-id: dao-id }
      {
        creator: tx-sender,
        name: dao-name,
        target-product-id: target-product-id,
        target-quantity: target-quantity,
        current-funds: u0,
        member-count: u1,
        is-executed: false,
        created-at: block-height
      }
    )
    (map-set dao-members
      { dao-id: dao-id, member: tx-sender }
      { contribution: u0, member-target-quantity: u0 }
    )
    (var-set next-dao-id (+ dao-id u1))
    (ok dao-id)
  )
)

;; Join a DAO
(define-public (join-dao (dao-id uint) (member-quantity uint))
  (begin
    (asserts! (> dao-id u0) ERR-INVALID-PRODUCT)
    (asserts! (> member-quantity u0) ERR-INVALID-QUANTITY)
    (let
      (
        (dao (unwrap! (map-get? daos { dao-id: dao-id }) ERR-DAO-NOT-FOUND))
      )
      (asserts! (not (get is-executed dao)) ERR-INVALID-PRODUCT)
      (map-set dao-members
        { dao-id: dao-id, member: tx-sender }
        { contribution: u0, member-target-quantity: member-quantity }
      )
      (map-set daos
        { dao-id: dao-id }
        (merge dao { member-count: (+ (get member-count dao) u1) })
      )
      (ok true)
    )
  )
)

;; Contribute funds to a DAO
(define-public (contribute-to-dao (dao-id uint) (amount uint))
  (begin
    (asserts! (> dao-id u0) ERR-INVALID-PRODUCT)
    (asserts! (> amount u0) ERR-INVALID-QUANTITY)
    (let
      (
        (dao (unwrap! (map-get? daos { dao-id: dao-id }) ERR-DAO-NOT-FOUND))
        (member (unwrap! (map-get? dao-members { dao-id: dao-id, member: tx-sender }) ERR-UNAUTHORIZED))
      )
      (map-set dao-members
        { dao-id: dao-id, member: tx-sender }
        (merge member { contribution: (+ (get contribution member) amount) })
      )
      (map-set daos
        { dao-id: dao-id }
        (merge dao { current-funds: (+ (get current-funds dao) amount) })
      )
      (ok true)
    )
  )
)

;; Execute DAO purchase (only by creator)
(define-public (execute-dao-purchase (dao-id uint))
  (begin
    (asserts! (> dao-id u0) ERR-INVALID-PRODUCT)
    (let
      (
        (dao (unwrap! (map-get? daos { dao-id: dao-id }) ERR-DAO-NOT-FOUND))
        (product (unwrap! (map-get? products { product-id: (get target-product-id dao) }) ERR-PRODUCT-NOT-FOUND))
        (total-price (* (get target-quantity dao) (get price-per-unit product)))
      )
      (asserts! (is-eq tx-sender (get creator dao)) ERR-UNAUTHORIZED)
      (asserts! (>= (get current-funds dao) total-price) ERR-INSUFFICIENT-BALANCE)
      (asserts! (>= (get quantity-available product) (get target-quantity dao)) ERR-INSUFFICIENT-BALANCE)
      (map-set daos
        { dao-id: dao-id }
        (merge dao { is-executed: true })
      )
      (ok true)
    )
  )
)

;; Set platform fee (owner only)
(define-public (set-platform-fee (new-fee uint))
  (begin
    ;; Validate fee is within reasonable range before setting
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
    (asserts! (<= new-fee u10) ERR-INVALID-PRODUCT)
    (var-set platform-fee-percent new-fee)
    (ok true)
  )
)

;; Read-only: Get product details
(define-read-only (get-product (product-id uint))
  (map-get? products { product-id: product-id })
)

;; Read-only: Get seller reputation
(define-read-only (get-seller-reputation (seller principal))
  (map-get? seller-reputation { seller: seller })
)

;; Read-only: Get DAO details
(define-read-only (get-dao (dao-id uint))
  (map-get? daos { dao-id: dao-id })
)

;; Read-only: Get DAO member info
(define-read-only (get-dao-member (dao-id uint) (member principal))
  (map-get? dao-members { dao-id: dao-id, member: member })
)

;; Read-only: Get purchase details
(define-read-only (get-purchase (buyer principal) (purchase-id uint))
  (map-get? purchases { buyer: buyer, purchase-id: purchase-id })
)

;; Read-only: Get platform info
(define-read-only (get-platform-info)
  {
    owner: (var-get contract-owner),
    platform-fee-percent: (var-get platform-fee-percent),
    next-product-id: (var-get next-product-id),
    next-dao-id: (var-get next-dao-id)
  }
)
