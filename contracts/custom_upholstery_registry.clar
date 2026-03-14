;; title: custom_upholstery_registry
;; version: 1.0.0
;; summary: Smart contract for Custom Upholstery Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var next-order-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map upholstery-orders
  { order-id: uint }
  {
    customer: principal,
    fabric-type: (string-ascii 50),
    color: (string-ascii 30),
    dimensions: (string-ascii 100),
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    price: uint
  }
)

(define-map customer-orders
  { customer: principal, order-index: uint }
  { order-id: uint }
)

(define-map upholsterers
  { address: principal }
  {
    name: (string-ascii 50),
    rating: uint,
    total-projects: uint,
    joined-at: uint
  }
)

(define-read-only (get-order (order-id uint))
  (map-get? upholstery-orders { order-id: order-id })
)

(define-read-only (get-upholsterer-info (address principal))
  (map-get? upholsterers { address: address })
)

(define-read-only (get-next-order-id)
  (var-get next-order-id)
)

(define-public (create-order (fabric-type (string-ascii 50)) (color (string-ascii 30)) (dimensions (string-ascii 100)) (price uint))
  (let
    (
      (order-id (var-get next-order-id))
    )
    (if (> price u0)
      (begin
        (map-set upholstery-orders
          { order-id: order-id }
          {
            customer: tx-sender,
            fabric-type: fabric-type,
            color: color,
            dimensions: dimensions,
            status: "pending",
            created-at: burn-block-height,
            completed-at: u0,
            price: price
          }
        )
        (map-set customer-orders
          { customer: tx-sender, order-index: order-id }
          { order-id: order-id }
        )
        (var-set next-order-id (+ order-id u1))
        (ok order-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-order-status (order-id uint) (new-status (string-ascii 20)))
  (let
    (
      (order (map-get? upholstery-orders { order-id: order-id }))
    )
    (if (is-some order)
      (if (is-eq tx-sender (get customer (unwrap-panic order)))
        (begin
          (map-set upholstery-orders
            { order-id: order-id }
            (merge (unwrap-panic order) { status: new-status })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (register-upholsterer (name (string-ascii 50)))
  (let
    (
      (existing (map-get? upholsterers { address: tx-sender }))
    )
    (if (is-none existing)
      (begin
        (map-set upholsterers
          { address: tx-sender }
          {
            name: name,
            rating: u5,
            total-projects: u0,
            joined-at: burn-block-height
          }
        )
        (ok true)
      )
      (err ERR-ALREADY-EXISTS)
    )
  )
)

(define-public (complete-order (order-id uint))
  (let
    (
      (order (map-get? upholstery-orders { order-id: order-id }))
    )
    (if (is-some order)
      (begin
        (map-set upholstery-orders
          { order-id: order-id }
          (merge (unwrap-panic order) { status: "completed", completed-at: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (rate-upholsterer (address principal) (rating uint))
  (let
    (
      (upholsterer (map-get? upholsterers { address: address }))
    )
    (if (and (is-some upholsterer) (<= rating u10))
      (begin
        (map-set upholsterers
          { address: address }
          (merge (unwrap-panic upholsterer) { rating: rating })
        )
        (ok true)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)
