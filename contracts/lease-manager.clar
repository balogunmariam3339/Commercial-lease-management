;; lease-manager
;; Commercial lease management: agreements, rent escalations, maintenance, payments, communications

;; Constants and errors
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LEASE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-PAYMENT-NOT-FOUND (err u104))
(define-constant ERR-REQUEST-NOT-FOUND (err u105))
(define-constant ERR-NEGATIVE-AMOUNT (err u106))
(define-constant ERR-NOT-FOUND (err u107))

;; Status and enums
(define-constant LEASE-ACTIVE u1)
(define-constant LEASE-PENDING u2)
(define-constant LEASE-EXPIRED u3)
(define-constant LEASE-TERMINATED u4)

(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-URGENT u4)

(define-constant REQ-SUBMITTED u1)
(define-constant REQ-INPROGRESS u2)
(define-constant REQ-COMPLETED u3)
(define-constant REQ-CANCELLED u4)

(define-constant CAT-GENERAL u1)
(define-constant CAT-URGENT u2)
(define-constant CAT-MAINTENANCE u3)
(define-constant CAT-PAYMENT u4)

;; Data vars
(define-data-var lease-id-nonce uint u0)
(define-data-var payment-id-nonce uint u0)
(define-data-var request-id-nonce uint u0)
(define-data-var message-id-nonce uint u0)

;; Access control
(define-map landlords { who: principal } { authorized: bool })
(define-map property-managers { who: principal } { authorized: bool })

;; Core data
(define-map leases
  { lease-id: uint }
  {
    property-id: uint,
    tenant: principal,
    landlord: principal,
    start-date: uint,
    end-date: uint,
    base-rent: uint,
    escalation-rate-bps: uint, ;; basis points (1% = 100 bps)
    status: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map payments
  { payment-id: uint }
  {
    lease-id: uint,
    amount: uint,
    payment-date: uint,
    period-start: uint,
    period-end: uint,
    method: (string-ascii 30),
    recorded-by: principal
  }
)

(define-map maintenance-requests
  { request-id: uint }
  {
    property-id: uint,
    tenant: principal,
    description: (string-ascii 200),
    priority: uint,
    status: uint,
    submitted-date: uint,
    completion-date: (optional uint)
  }
)

(define-map communications
  { message-id: uint }
  {
    lease-id: uint,
    sender: principal,
    recipient: principal,
    content: (string-ascii 200),
    category: uint,
    sent-date: uint,
    read: bool
  }
)

;; Private helpers
(define-private (is-owner) (is-eq tx-sender CONTRACT-OWNER))
(define-private (is-landlord (p principal)) (default-to false (get authorized (map-get? landlords { who: p }))))
(define-private (am-landlord) (is-landlord tx-sender))
(define-private (is-manager (p principal)) (default-to false (get authorized (map-get? property-managers { who: p }))))
(define-private (am-manager) (is-manager tx-sender))

;; Admin: authorize roles
(define-public (authorize-landlord (who principal))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (map-set landlords { who: who } { authorized: true })
    (ok true)
  )
)

(define-public (authorize-manager (who principal))
  (begin
    (asserts! (is-owner) ERR-NOT-AUTHORIZED)
    (map-set property-managers { who: who } { authorized: true })
    (ok true)
  )
)

;; Create lease
(define-public (create-lease
  (property-id uint)
  (tenant principal)
  (start-date uint)
  (end-date uint)
  (base-rent uint)
  (escalation-rate-bps uint))
  (let ((lid (+ (var-get lease-id-nonce) u1)))
    (asserts! (or (is-owner) (am-landlord) (am-manager)) ERR-NOT-AUTHORIZED)
    (asserts! (> end-date start-date) ERR-INVALID-STATUS)
    (asserts! (> base-rent u0) ERR-NEGATIVE-AMOUNT)
    (map-set leases { lease-id: lid }
      {
        property-id: property-id,
        tenant: tenant,
        landlord: tx-sender,
        start-date: start-date,
        end-date: end-date,
        base-rent: base-rent,
        escalation-rate-bps: escalation-rate-bps,
        status: LEASE-ACTIVE,
        created-at: block-height,
        updated-at: block-height
      })
    (var-set lease-id-nonce lid)
    (ok lid)
  )
)

;; Update lease status
(define-public (update-lease-status (lease-id uint) (new-status uint))
  (let ((lease (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND)))
    (asserts! (or (is-owner) (am-landlord) (am-manager)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u4)) ERR-INVALID-STATUS)
    (map-set leases { lease-id: lease-id } (merge lease { status: new-status, updated-at: block-height }))
    (ok true)
  )
)

;; Calculate escalated rent for N years from start
(define-read-only (calculate-escalated-rent (lease-id uint) (years uint))
  (let ((lease (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND))
        (base (get base-rent lease))
        (rate (get escalation-rate-bps lease)))
    (ok (fold apply-escalation (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) 
        (tuple (rent base) (rate rate) (target years))))
  )
)

(define-private (apply-escalation (yr uint) (state (tuple (rent uint) (rate uint) (target uint))))
  (if (<= yr (get target state))
      (tuple 
        (rent (/ (* (get rent state) (+ u10000 (get rate state))) u10000))
        (rate (get rate state))
        (target (get target state)))
      state)
)

;; Record a rent payment
(define-public (record-payment
  (lease-id uint)
  (amount uint)
  (period-start uint)
  (period-end uint)
  (method (string-ascii 30)))
  (let ((pid (+ (var-get payment-id-nonce) u1))
        (lease (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND)))
    (asserts! (or (is-owner) (am-landlord) (am-manager)) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-NEGATIVE-AMOUNT)
    (map-set payments { payment-id: pid }
      {
        lease-id: lease-id,
        amount: amount,
        payment-date: block-height,
        period-start: period-start,
        period-end: period-end,
        method: method,
        recorded-by: tx-sender
      })
    (var-set payment-id-nonce pid)
    (ok pid)
  )
)

;; Submit maintenance request (tenant)
(define-public (submit-maintenance-request
  (property-id uint)
  (description (string-ascii 200))
  (priority uint))
  (let ((rid (+ (var-get request-id-nonce) u1)))
    ;; tenant submits; allow anyone; in practice, front-end constrains
    (asserts! (and (>= priority u1) (<= priority u4)) ERR-INVALID-STATUS)
    (map-set maintenance-requests { request-id: rid }
      {
        property-id: property-id,
        tenant: tx-sender,
        description: description,
        priority: priority,
        status: REQ-SUBMITTED,
        submitted-date: block-height,
        completion-date: none
      })
    (var-set request-id-nonce rid)
    (ok rid)
  )
)

;; Update maintenance request status (landlord/manager)
(define-public (update-maintenance-status (request-id uint) (new-status uint) (maybe-completed (optional uint)))
  (let ((req (unwrap! (map-get? maintenance-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND)))
    (asserts! (or (is-owner) (am-landlord) (am-manager)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-status u1) (<= new-status u4)) ERR-INVALID-STATUS)
    (map-set maintenance-requests { request-id: request-id }
      (merge req { status: new-status, completion-date: maybe-completed }))
    (ok true)
  )
)

;; Send communication message
(define-public (send-message
  (lease-id uint)
  (recipient principal)
  (content (string-ascii 200))
  (category uint))
  (let ((mid (+ (var-get message-id-nonce) u1))
        (lease (unwrap! (map-get? leases { lease-id: lease-id }) ERR-LEASE-NOT-FOUND)))
    (asserts! (or (is-owner) (am-landlord) (am-manager) (is-eq tx-sender (get tenant lease))) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= category u1) (<= category u4)) ERR-INVALID-STATUS)
    (map-set communications { message-id: mid }
      {
        lease-id: lease-id,
        sender: tx-sender,
        recipient: recipient,
        content: content,
        category: category,
        sent-date: block-height,
        read: false
      })
    (var-set message-id-nonce mid)
    (ok mid)
  )
)

;; Mark message read (recipient)
(define-public (mark-read (message-id uint))
  (let ((msg (unwrap! (map-get? communications { message-id: message-id }) ERR-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get recipient msg)) ERR-NOT-AUTHORIZED)
    (map-set communications { message-id: message-id } (merge msg { read: true }))
    (ok true)
  )
)

;; Read-only queries
(define-read-only (get-lease (lease-id uint)) (map-get? leases { lease-id: lease-id }))
(define-read-only (get-payment (payment-id uint)) (map-get? payments { payment-id: payment-id }))
(define-read-only (get-request (request-id uint)) (map-get? maintenance-requests { request-id: request-id }))
(define-read-only (get-message (message-id uint)) (map-get? communications { message-id: message-id }))
(define-read-only (is-authorized-landlord (p principal)) (is-landlord p))
(define-read-only (is-authorized-manager (p principal)) (is-manager p))
(define-read-only (lease-count) (var-get lease-id-nonce))
(define-read-only (payment-count) (var-get payment-id-nonce))
(define-read-only (request-count) (var-get request-id-nonce))
(define-read-only (message-count) (var-get message-id-nonce))


;; title: lease-manager
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

