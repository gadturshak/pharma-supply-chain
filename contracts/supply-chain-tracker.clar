(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-stakeholder (err u203))
(define-constant err-invalid-transfer (err u204))
(define-constant err-batch-not-available (err u205))
(define-constant err-same-holder (err u206))
(define-constant err-invalid-role (err u207))

(define-constant role-manufacturer u1)
(define-constant role-distributor u2)
(define-constant role-pharmacy u3)
(define-constant role-hospital u4)
(define-constant role-regulator u5)

(define-map stakeholders
  { stakeholder-id: principal }
  {
    name: (string-ascii 100),
    role: uint,
    license-number: (string-ascii 30),
    address: (string-ascii 200),
    contact-info: (string-ascii 100),
    is-active: bool,
    registered-at: uint,
    registered-by: principal,
  }
)

(define-map batch-ownership
  { batch-id: (string-ascii 20) }
  {
    current-holder: principal,
    previous-holder: (optional principal),
    quantity-held: uint,
    received-at: uint,
    status: (string-ascii 20),
  }
)

(define-map transfers
  { transfer-id: uint }
  {
    batch-id: (string-ascii 20),
    from-stakeholder: principal,
    to-stakeholder: principal,
    quantity: uint,
    transfer-date: uint,
    transport-conditions: (string-ascii 100),
    verified-by: (optional principal),
    notes: (string-ascii 200),
    created-at: uint,
  }
)

(define-map supply-chain-events
  { event-id: uint }
  {
    batch-id: (string-ascii 20),
    event-type: (string-ascii 30),
    stakeholder: principal,
    event-date: uint,
    location: (string-ascii 100),
    description: (string-ascii 200),
    temperature: (optional int),
    humidity: (optional uint),
    created-at: uint,
  }
)

(define-map compliance-checks
  { check-id: uint }
  {
    batch-id: (string-ascii 20),
    regulator: principal,
    check-date: uint,
    check-type: (string-ascii 50),
    result: (string-ascii 20),
    findings: (string-ascii 300),
    created-at: uint,
  }
)

(define-map batch-freeze
  { batch-id: (string-ascii 20) }
  {
    is-frozen: bool,
    set-by: principal,
    set-at: uint,
  }
)

(define-data-var next-transfer-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var next-check-id uint u1)

(define-map authorized-regulators
  principal
  bool
)

(map-set authorized-regulators contract-owner true)

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-regulator (regulator principal))
  (or
    (is-eq regulator contract-owner)
    (default-to false (map-get? authorized-regulators regulator))
  )
)

(define-private (is-valid-role (role uint))
  (and (>= role role-manufacturer) (<= role role-regulator))
)

;; Register a new regulator
(define-public (register-regulator (regulator principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-regulators regulator true))
  )
)

;; Register a new stakeholder in the supply chain
(define-public (register-stakeholder
    (stakeholder-id principal)
    (name (string-ascii 100))
    (role uint)
    (license-number (string-ascii 30))
    (address (string-ascii 200))
    (contact-info (string-ascii 100))
  )
  (begin
    (asserts! (is-valid-role role) err-invalid-role)
    (asserts! (> (len name) u0) err-invalid-stakeholder)
    (asserts! (> (len license-number) u0) err-invalid-stakeholder)

    (map-set stakeholders { stakeholder-id: stakeholder-id } {
      name: name,
      role: role,
      license-number: license-number,
      address: address,
      contact-info: contact-info,
      is-active: true,
      registered-at: stacks-block-height,
      registered-by: tx-sender,
    })
    (ok true)
  )
)

;; Initialize batch ownership when first created
(define-public (initialize-batch-ownership
    (batch-id (string-ascii 20))
    (initial-holder principal)
    (quantity uint)
  )
  (let ((stakeholder-info (map-get? stakeholders { stakeholder-id: initial-holder })))
    (asserts! (is-some stakeholder-info) err-not-found)
    (asserts!
      (is-eq (get role (unwrap-panic stakeholder-info)) role-manufacturer)
      err-unauthorized
    )
    (asserts! (is-eq tx-sender initial-holder) err-unauthorized)

    (map-set batch-ownership { batch-id: batch-id } {
      current-holder: initial-holder,
      previous-holder: none,
      quantity-held: quantity,
      received-at: stacks-block-height,
      status: "manufactured",
    })
    (ok true)
  )
)

(define-public (freeze-batch (batch-id (string-ascii 20)))
  (let ((current-ownership (map-get? batch-ownership { batch-id: batch-id })))
    (asserts! (is-authorized-regulator tx-sender) err-unauthorized)
    (asserts! (is-some current-ownership) err-not-found)

    (map-set batch-freeze { batch-id: batch-id } {
      is-frozen: true,
      set-by: tx-sender,
      set-at: stacks-block-height,
    })
    (ok true)
  )
)

(define-public (unfreeze-batch (batch-id (string-ascii 20)))
  (let ((current-ownership (map-get? batch-ownership { batch-id: batch-id })))
    (asserts! (is-authorized-regulator tx-sender) err-unauthorized)
    (asserts! (is-some current-ownership) err-not-found)

    (map-set batch-freeze { batch-id: batch-id } {
      is-frozen: false,
      set-by: tx-sender,
      set-at: stacks-block-height,
    })
    (ok true)
  )
)

(define-public (transfer-batch
    (batch-id (string-ascii 20))
    (to-stakeholder principal)
    (quantity uint)
    (transport-conditions (string-ascii 100))
    (notes (string-ascii 200))
  )
  (let (
      (transfer-id (var-get next-transfer-id))
      (current-ownership (map-get? batch-ownership { batch-id: batch-id }))
      (to-stakeholder-info (map-get? stakeholders { stakeholder-id: to-stakeholder }))
      (freeze-info (map-get? batch-freeze { batch-id: batch-id }))
    )
    (asserts! (is-some current-ownership) err-not-found)
    (asserts! (is-some to-stakeholder-info) err-not-found)
    (asserts!
      (is-eq tx-sender (get current-holder (unwrap-panic current-ownership)))
      err-unauthorized
    )
    (asserts! (not (is-eq tx-sender to-stakeholder)) err-same-holder)
    (asserts! (>= (get quantity-held (unwrap-panic current-ownership)) quantity)
      err-batch-not-available
    )
    (asserts! (get is-active (unwrap-panic to-stakeholder-info))
      err-invalid-stakeholder
    )
    (asserts!
      (or (is-none freeze-info) (not (get is-frozen (unwrap-panic freeze-info))))
      err-invalid-transfer
    )

    (map-set transfers { transfer-id: transfer-id } {
      batch-id: batch-id,
      from-stakeholder: tx-sender,
      to-stakeholder: to-stakeholder,
      quantity: quantity,
      transfer-date: stacks-block-height,
      transport-conditions: transport-conditions,
      verified-by: none,
      notes: notes,
      created-at: stacks-block-height,
    })

    (map-set batch-ownership { batch-id: batch-id } {
      current-holder: to-stakeholder,
      previous-holder: (some tx-sender),
      quantity-held: quantity,
      received-at: stacks-block-height,
      status: "transferred",
    })

    (var-set next-transfer-id (+ transfer-id u1))
    (ok transfer-id)
  )
)

;; Log supply chain event
(define-public (log-event
    (batch-id (string-ascii 20))
    (event-type (string-ascii 30))
    (event-date uint)
    (location (string-ascii 100))
    (description (string-ascii 200))
    (temperature (optional int))
    (humidity (optional uint))
  )
  (let (
      (event-id (var-get next-event-id))
      (current-ownership (map-get? batch-ownership { batch-id: batch-id }))
      (stakeholder-info (map-get? stakeholders { stakeholder-id: tx-sender }))
    )
    (asserts! (is-some current-ownership) err-not-found)
    (asserts! (is-some stakeholder-info) err-unauthorized)

    (map-set supply-chain-events { event-id: event-id } {
      batch-id: batch-id,
      event-type: event-type,
      stakeholder: tx-sender,
      event-date: event-date,
      location: location,
      description: description,
      temperature: temperature,
      humidity: humidity,
      created-at: stacks-block-height,
    })

    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

;; Record compliance check
(define-public (record-compliance-check
    (batch-id (string-ascii 20))
    (check-date uint)
    (check-type (string-ascii 50))
    (result (string-ascii 20))
    (findings (string-ascii 300))
  )
  (let ((check-id (var-get next-check-id)))
    (asserts! (is-authorized-regulator tx-sender) err-unauthorized)

    (map-set compliance-checks { check-id: check-id } {
      batch-id: batch-id,
      regulator: tx-sender,
      check-date: check-date,
      check-type: check-type,
      result: result,
      findings: findings,
      created-at: stacks-block-height,
    })

    (var-set next-check-id (+ check-id u1))
    (ok check-id)
  )
)

;; Verify transfer by authorized party
(define-public (verify-transfer (transfer-id uint))
  (let ((transfer-info (map-get? transfers { transfer-id: transfer-id })))
    (asserts! (is-some transfer-info) err-not-found)
    (asserts!
      (or
        (is-authorized-regulator tx-sender)
        (is-eq tx-sender (get to-stakeholder (unwrap-panic transfer-info)))
      )
      err-unauthorized
    )

    (map-set transfers { transfer-id: transfer-id }
      (merge (unwrap-panic transfer-info) { verified-by: (some tx-sender) })
    )
    (ok true)
  )
)

;; Deactivate stakeholder
(define-public (deactivate-stakeholder (stakeholder-id principal))
  (let ((stakeholder-info (map-get? stakeholders { stakeholder-id: stakeholder-id })))
    (asserts! (is-some stakeholder-info) err-not-found)
    (asserts! (or (is-contract-owner) (is-authorized-regulator tx-sender))
      err-owner-only
    )

    (map-set stakeholders { stakeholder-id: stakeholder-id }
      (merge (unwrap-panic stakeholder-info) { is-active: false })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get stakeholder information
(define-read-only (get-stakeholder-info (stakeholder-id principal))
  (map-get? stakeholders { stakeholder-id: stakeholder-id })
)

;; Get current batch holder
(define-read-only (get-current-holder (batch-id (string-ascii 20)))
  (map-get? batch-ownership { batch-id: batch-id })
)

;; Get transfer details
(define-read-only (get-transfer-details (transfer-id uint))
  (map-get? transfers { transfer-id: transfer-id })
)

;; Get supply chain event
(define-read-only (get-supply-chain-event (event-id uint))
  (map-get? supply-chain-events { event-id: event-id })
)

;; Get compliance check
(define-read-only (get-compliance-check (check-id uint))
  (map-get? compliance-checks { check-id: check-id })
)

;; Check if stakeholder is registered and active
(define-read-only (is-stakeholder-active (stakeholder-id principal))
  (match (map-get? stakeholders { stakeholder-id: stakeholder-id })
    stakeholder-info (get is-active stakeholder-info)
    false
  )
)

;; Check if regulator is authorized
(define-read-only (is-regulator-authorized (regulator principal))
  (default-to false (map-get? authorized-regulators regulator))
)

;; Get stakeholder role
(define-read-only (get-stakeholder-role (stakeholder-id principal))
  (match (map-get? stakeholders { stakeholder-id: stakeholder-id })
    stakeholder-info (some (get role stakeholder-info))
    none
  )
)

;; Verify complete supply chain for a batch
(define-read-only (verify-supply-chain (batch-id (string-ascii 20)))
  (let ((current-ownership (map-get? batch-ownership { batch-id: batch-id })))
    (match current-ownership
      ownership-info (some {
        current-holder: (get current-holder ownership-info),
        status: (get status ownership-info),
        quantity: (get quantity-held ownership-info),
        last-update: (get received-at ownership-info),
        has-previous-holder: (is-some (get previous-holder ownership-info)),
      })
      none
    )
  )
)

;; Get next counter values
(define-read-only (get-next-transfer-id)
  (var-get next-transfer-id)
)

(define-read-only (get-next-event-id)
  (var-get next-event-id)
)

(define-read-only (get-next-check-id)
  (var-get next-check-id)
)

(define-read-only (is-batch-frozen (batch-id (string-ascii 20)))
  (match (map-get? batch-freeze { batch-id: batch-id })
    info (get is-frozen info)
    false
  )
)
