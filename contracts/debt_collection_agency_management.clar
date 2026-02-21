;; title: debt_collection_agency_management
;; version: 1.0.0
;; summary: Smart contract for Debt Collection Agency Management

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-AMOUNT u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u422)

(define-data-var contract-owner principal tx-sender)
(define-data-var agency-count uint u0)

(define-map debtors
  { debtor-id: uint }
  { name: (string-ascii 64), amount-owed: uint, status: (string-ascii 16), created-at: uint }
)

(define-map collection-cases
  { case-id: uint }
  { debtor-id: uint, assigned-agent: principal, progress: uint, last-update: uint }
)

(define-map agents
  { agent-address: principal }
  { name: (string-ascii 64), active: bool, cases-handled: uint }
)

(define-map payments
  { payment-id: uint }
  { case-id: uint, amount-paid: uint, payment-date: uint }
)

(define-data-var payment-counter uint u0)

(define-public (register-debtor (name (string-ascii 64)) (amount uint))
  (let ((debtor-id (+ (var-get agency-count) u1)))
    (if (> amount u0)
      (begin
        (map-set debtors
          { debtor-id: debtor-id }
          { name: name, amount-owed: amount, status: "active", created-at: burn-block-height }
        )
        (var-set agency-count debtor-id)
        (ok debtor-id)
      )
      (err ERR-INVALID-AMOUNT)
    )
  )
)

(define-public (assign-agent (case-id uint) (debtor-id uint) (agent principal))
  (if (is-eq tx-sender (var-get contract-owner))
    (begin
      (map-set collection-cases
        { case-id: case-id }
        { debtor-id: debtor-id, assigned-agent: agent, progress: u0, last-update: burn-block-height }
      )
      (ok true)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (register-agent (agent-address principal) (agent-name (string-ascii 64)))
  (if (is-eq tx-sender (var-get contract-owner))
    (begin
      (map-set agents
        { agent-address: agent-address }
        { name: agent-name, active: true, cases-handled: u0 }
      )
      (ok true)
    )
    (err ERR-UNAUTHORIZED)
  )
)

(define-public (record-payment (case-id uint) (amount uint))
  (let ((payment-id (+ (var-get payment-counter) u1)))
    (if (> amount u0)
      (begin
        (map-set payments
          { payment-id: payment-id }
          { case-id: case-id, amount-paid: amount, payment-date: burn-block-height }
        )
        (var-set payment-counter payment-id)
        (ok payment-id)
      )
      (err ERR-INVALID-AMOUNT)
    )
  )
)

(define-public (update-case-progress (case-id uint) (progress uint))
  (let ((current-case (map-get? collection-cases { case-id: case-id })))
    (match current-case
      case-data
      (if (is-eq tx-sender (get assigned-agent case-data))
        (begin
          (map-set collection-cases
            { case-id: case-id }
            (merge case-data { progress: progress, last-update: burn-block-height })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-debtor (debtor-id uint))
  (map-get? debtors { debtor-id: debtor-id })
)

(define-read-only (get-case (case-id uint))
  (map-get? collection-cases { case-id: case-id })
)

(define-read-only (get-agent-info (agent-address principal))
  (map-get? agents { agent-address: agent-address })
)
