;; Quality Assurance Audit Trail Contract for Pharmaceutical Supply Chain
;; This contract manages quality audit scheduling, inspector certifications, audit execution, 
;; and compliance scoring across the pharmaceutical supply chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-unauthorized (err u302))
(define-constant err-invalid-inspector (err u303))
(define-constant err-invalid-audit (err u304))
(define-constant err-audit-exists (err u305))
(define-constant err-audit-not-scheduled (err u306))
(define-constant err-audit-already-completed (err u307))
(define-constant err-invalid-score (err u308))
(define-constant err-certificate-expired (err u309))
(define-constant err-invalid-facility (err u310))

;; Inspector certification levels
(define-constant cert-level-junior u1)
(define-constant cert-level-senior u2)
(define-constant cert-level-expert u3)
(define-constant cert-level-chief u4)

;; Audit types
(define-constant audit-type-routine u1)
(define-constant audit-type-compliance u2)
(define-constant audit-type-investigation u3)
(define-constant audit-type-follow-up u4)

;; Audit status
(define-constant status-scheduled u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Inspector certification structure
(define-map inspector-certifications
  { inspector-id: principal }
  {
    name: (string-ascii 100),
    certification-level: uint,
    specializations: (list 5 (string-ascii 50)),
    license-number: (string-ascii 30),
    certification-date: uint,
    expiry-date: uint,
    issuing-authority: (string-ascii 100),
    is-active: bool,
    total-audits-completed: uint,
    average-audit-score: uint,
    created-at: uint
  }
)

;; Facility registration structure
(define-map registered-facilities
  { facility-id: (string-ascii 30) }
  {
    name: (string-ascii 100),
    facility-type: (string-ascii 50),
    owner: principal,
    address: (string-ascii 200),
    license-number: (string-ascii 30),
    last-audit-date: (optional uint),
    compliance-score: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Audit schedule structure
(define-map audit-schedules
  { audit-id: uint }
  {
    facility-id: (string-ascii 30),
    inspector-id: principal,
    audit-type: uint,
    scheduled-date: uint,
    estimated-duration: uint,
    audit-scope: (string-ascii 200),
    priority-level: uint,
    status: uint,
    created-by: principal,
    created-at: uint
  }
)

;; Audit execution and results
(define-map audit-results
  { audit-id: uint }
  {
    actual-start-date: uint,
    actual-end-date: uint,
    inspector-id: principal,
    facility-id: (string-ascii 30),
    audit-type: uint,
    areas-audited: (list 10 (string-ascii 50)),
    compliance-score: uint,
    critical-findings: uint,
    major-findings: uint,
    minor-findings: uint,
    recommendations: (string-ascii 500),
    next-audit-due: uint,
    final-status: (string-ascii 20),
    verified-by: (optional principal),
    created-at: uint
  }
)

;; Audit findings details
(define-map audit-findings
  { finding-id: uint }
  {
    audit-id: uint,
    finding-type: (string-ascii 20),
    severity-level: uint,
    area: (string-ascii 50),
    description: (string-ascii 300),
    corrective-action: (string-ascii 300),
    due-date: uint,
    status: (string-ascii 20),
    verified-by: (optional principal),
    verification-date: (optional uint),
    created-at: uint
  }
)

;; Compliance history tracking
(define-map facility-compliance-history
  { history-id: uint }
  {
    facility-id: (string-ascii 30),
    audit-date: uint,
    compliance-score: uint,
    trend: (string-ascii 20),
    inspector-id: principal,
    key-metrics: (string-ascii 200),
    created-at: uint
  }
)

;; Counters
(define-data-var next-audit-id uint u1)
(define-data-var next-finding-id uint u1)
(define-data-var next-history-id uint u1)

;; Authorized audit managers
(define-map authorized-audit-managers principal bool)

;; Inspector performance tracking
(define-map inspector-performance
  { inspector-id: principal }
  {
    audits-this-period: uint,
    average-completion-time: uint,
    quality-rating: uint,
    last-performance-review: uint
  }
)

;; Initialize contract owner as authorized audit manager
(map-set authorized-audit-managers contract-owner true)

;; Authorization functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-audit-manager (manager principal))
  (default-to false (map-get? authorized-audit-managers manager))
)

(define-private (is-valid-cert-level (level uint))
  (and (>= level cert-level-junior) (<= level cert-level-chief))
)

(define-private (is-valid-audit-type (audit-type uint))
  (and (>= audit-type audit-type-routine) (<= audit-type audit-type-follow-up))
)

(define-private (is-valid-compliance-score (score uint))
  (and (>= score u0) (<= score u100))
)

;; Register a new audit manager
(define-public (register-audit-manager (manager principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-audit-managers manager true))
  )
)

;; Certify a new inspector
(define-public (certify-inspector
  (inspector-id principal)
  (name (string-ascii 100))
  (certification-level uint)
  (specializations (list 5 (string-ascii 50)))
  (license-number (string-ascii 30))
  (expiry-date uint)
  (issuing-authority (string-ascii 100))
)
  (begin
    (asserts! (is-authorized-audit-manager tx-sender) err-unauthorized)
    (asserts! (is-valid-cert-level certification-level) err-invalid-inspector)
    (asserts! (> (len name) u0) err-invalid-inspector)
    (asserts! (> (len license-number) u0) err-invalid-inspector)
    (asserts! (> expiry-date stacks-block-height) err-certificate-expired)
    
    (map-set inspector-certifications
      { inspector-id: inspector-id }
      {
        name: name,
        certification-level: certification-level,
        specializations: specializations,
        license-number: license-number,
        certification-date: stacks-block-height,
        expiry-date: expiry-date,
        issuing-authority: issuing-authority,
        is-active: true,
        total-audits-completed: u0,
        average-audit-score: u0,
        created-at: stacks-block-height
      }
    )
    
    (map-set inspector-performance
      { inspector-id: inspector-id }
      {
        audits-this-period: u0,
        average-completion-time: u0,
        quality-rating: u85,
        last-performance-review: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Register a new facility for auditing
(define-public (register-facility
  (facility-id (string-ascii 30))
  (name (string-ascii 100))
  (facility-type (string-ascii 50))
  (owner principal)
  (address (string-ascii 200))
  (license-number (string-ascii 30))
)
  (begin
    (asserts! (is-authorized-audit-manager tx-sender) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-facility)
    (asserts! (> (len facility-id) u0) err-invalid-facility)
    (asserts! (> (len license-number) u0) err-invalid-facility)
    
    (map-set registered-facilities
      { facility-id: facility-id }
      {
        name: name,
        facility-type: facility-type,
        owner: owner,
        address: address,
        license-number: license-number,
        last-audit-date: none,
        compliance-score: u0,
        is-active: true,
        registered-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Schedule a new audit
(define-public (schedule-audit
  (facility-id (string-ascii 30))
  (inspector-id principal)
  (audit-type uint)
  (scheduled-date uint)
  (estimated-duration uint)
  (audit-scope (string-ascii 200))
  (priority-level uint)
)
  (let
    (
      (audit-id (var-get next-audit-id))
      (facility-info (map-get? registered-facilities { facility-id: facility-id }))
      (inspector-info (map-get? inspector-certifications { inspector-id: inspector-id }))
    )
    (asserts! (is-authorized-audit-manager tx-sender) err-unauthorized)
    (asserts! (is-some facility-info) err-not-found)
    (asserts! (is-some inspector-info) err-not-found)
    (asserts! (is-valid-audit-type audit-type) err-invalid-audit)
    (asserts! (get is-active (unwrap-panic facility-info)) err-invalid-facility)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-invalid-inspector)
    (asserts! (> scheduled-date stacks-block-height) err-invalid-audit)
    
    (map-set audit-schedules
      { audit-id: audit-id }
      {
        facility-id: facility-id,
        inspector-id: inspector-id,
        audit-type: audit-type,
        scheduled-date: scheduled-date,
        estimated-duration: estimated-duration,
        audit-scope: audit-scope,
        priority-level: priority-level,
        status: status-scheduled,
        created-by: tx-sender,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-audit-id (+ audit-id u1))
    (ok audit-id)
  )
)

;; Start an audit
(define-public (start-audit (audit-id uint))
  (let
    (
      (audit-info (map-get? audit-schedules { audit-id: audit-id }))
      (inspector-info (map-get? inspector-certifications { inspector-id: tx-sender }))
    )
    (asserts! (is-some audit-info) err-not-found)
    (asserts! (is-some inspector-info) err-unauthorized)
    (asserts! (is-eq tx-sender (get inspector-id (unwrap-panic audit-info))) err-unauthorized)
    (asserts! (is-eq (get status (unwrap-panic audit-info)) status-scheduled) err-audit-not-scheduled)
    (asserts! (get is-active (unwrap-panic inspector-info)) err-invalid-inspector)
    
    (map-set audit-schedules
      { audit-id: audit-id }
      (merge (unwrap-panic audit-info) { status: status-in-progress })
    )
    (ok true)
  )
)

;; Complete an audit with results
(define-public (complete-audit
  (audit-id uint)
  (areas-audited (list 10 (string-ascii 50)))
  (compliance-score uint)
  (critical-findings uint)
  (major-findings uint)
  (minor-findings uint)
  (recommendations (string-ascii 500))
  (next-audit-due uint)
)
  (let
    (
      (audit-info (map-get? audit-schedules { audit-id: audit-id }))
      (facility-info (map-get? registered-facilities { facility-id: (get facility-id (unwrap-panic audit-info)) }))
      (inspector-info (map-get? inspector-certifications { inspector-id: tx-sender }))
      (history-id (var-get next-history-id))
    )
    (asserts! (is-some audit-info) err-not-found)
    (asserts! (is-some facility-info) err-not-found)
    (asserts! (is-some inspector-info) err-unauthorized)
    (asserts! (is-eq tx-sender (get inspector-id (unwrap-panic audit-info))) err-unauthorized)
    (asserts! (is-eq (get status (unwrap-panic audit-info)) status-in-progress) err-audit-not-scheduled)
    (asserts! (is-valid-compliance-score compliance-score) err-invalid-score)
    
    ;; Record audit results
    (map-set audit-results
      { audit-id: audit-id }
      {
        actual-start-date: (get created-at (unwrap-panic audit-info)),
        actual-end-date: stacks-block-height,
        inspector-id: tx-sender,
        facility-id: (get facility-id (unwrap-panic audit-info)),
        audit-type: (get audit-type (unwrap-panic audit-info)),
        areas-audited: areas-audited,
        compliance-score: compliance-score,
        critical-findings: critical-findings,
        major-findings: major-findings,
        minor-findings: minor-findings,
        recommendations: recommendations,
        next-audit-due: next-audit-due,
        final-status: "completed",
        verified-by: none,
        created-at: stacks-block-height
      }
    )
    
    ;; Update audit schedule status
    (map-set audit-schedules
      { audit-id: audit-id }
      (merge (unwrap-panic audit-info) { status: status-completed })
    )
    
    ;; Update facility compliance score and last audit date
    (map-set registered-facilities
      { facility-id: (get facility-id (unwrap-panic audit-info)) }
      (merge (unwrap-panic facility-info) { 
        compliance-score: compliance-score,
        last-audit-date: (some stacks-block-height)
      })
    )
    
    ;; Record compliance history
    (map-set facility-compliance-history
      { history-id: history-id }
      {
        facility-id: (get facility-id (unwrap-panic audit-info)),
        audit-date: stacks-block-height,
        compliance-score: compliance-score,
        trend: (if (> compliance-score u80) "improving" "declining"),
        inspector-id: tx-sender,
        key-metrics: (get audit-scope (unwrap-panic audit-info)),
        created-at: stacks-block-height
      }
    )
    
    ;; Update inspector stats
    (let
      (
        (current-inspector-info (unwrap-panic inspector-info))
        (total-audits (+ (get total-audits-completed current-inspector-info) u1))
        (current-avg (get average-audit-score current-inspector-info))
        (new-avg (if (is-eq total-audits u1) 
                    compliance-score 
                    (/ (+ (* current-avg (- total-audits u1)) compliance-score) total-audits)))
      )
      (map-set inspector-certifications
        { inspector-id: tx-sender }
        (merge current-inspector-info {
          total-audits-completed: total-audits,
          average-audit-score: new-avg
        })
      )
    )
    
    (var-set next-history-id (+ history-id u1))
    (ok audit-id)
  )
)

;; Add specific audit finding
(define-public (add-audit-finding
  (audit-id uint)
  (finding-type (string-ascii 20))
  (severity-level uint)
  (area (string-ascii 50))
  (description (string-ascii 300))
  (corrective-action (string-ascii 300))
  (due-date uint)
)
  (let
    (
      (finding-id (var-get next-finding-id))
      (audit-info (map-get? audit-schedules { audit-id: audit-id }))
    )
    (asserts! (is-some audit-info) err-not-found)
    (asserts! (is-eq tx-sender (get inspector-id (unwrap-panic audit-info))) err-unauthorized)
    (asserts! (<= severity-level u3) err-invalid-audit)
    (asserts! (> (len description) u0) err-invalid-audit)
    
    (map-set audit-findings
      { finding-id: finding-id }
      {
        audit-id: audit-id,
        finding-type: finding-type,
        severity-level: severity-level,
        area: area,
        description: description,
        corrective-action: corrective-action,
        due-date: due-date,
        status: "open",
        verified-by: none,
        verification-date: none,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-finding-id (+ finding-id u1))
    (ok finding-id)
  )
)

;; Verify audit results by authorized manager
(define-public (verify-audit-results (audit-id uint))
  (let
    (
      (audit-results-info (map-get? audit-results { audit-id: audit-id }))
    )
    (asserts! (is-authorized-audit-manager tx-sender) err-unauthorized)
    (asserts! (is-some audit-results-info) err-not-found)
    
    (map-set audit-results
      { audit-id: audit-id }
      (merge (unwrap-panic audit-results-info) { verified-by: (some tx-sender) })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get inspector certification details
(define-read-only (get-inspector-certification (inspector-id principal))
  (map-get? inspector-certifications { inspector-id: inspector-id })
)

;; Get facility information
(define-read-only (get-facility-info (facility-id (string-ascii 30)))
  (map-get? registered-facilities { facility-id: facility-id })
)

;; Get audit schedule details
(define-read-only (get-audit-schedule (audit-id uint))
  (map-get? audit-schedules { audit-id: audit-id })
)

;; Get audit results
(define-read-only (get-audit-results (audit-id uint))
  (map-get? audit-results { audit-id: audit-id })
)

;; Get audit finding details
(define-read-only (get-audit-finding (finding-id uint))
  (map-get? audit-findings { finding-id: finding-id })
)

;; Get facility compliance history
(define-read-only (get-compliance-history (history-id uint))
  (map-get? facility-compliance-history { history-id: history-id })
)

;; Get inspector performance metrics
(define-read-only (get-inspector-performance (inspector-id principal))
  (map-get? inspector-performance { inspector-id: inspector-id })
)

;; Check if inspector certification is valid
(define-read-only (is-inspector-certified (inspector-id principal))
  (match (map-get? inspector-certifications { inspector-id: inspector-id })
    inspector-info
    (and
      (get is-active inspector-info)
      (> (get expiry-date inspector-info) stacks-block-height)
    )
    false
  )
)

;; Get facility compliance status
(define-read-only (get-facility-compliance-status (facility-id (string-ascii 30)))
  (match (map-get? registered-facilities { facility-id: facility-id })
    facility-info
    (some {
      compliance-score: (get compliance-score facility-info),
      last-audit: (get last-audit-date facility-info),
      status: (if (>= (get compliance-score facility-info) u80) "compliant" "non-compliant"),
      is-active: (get is-active facility-info)
    })
    none
  )
)

;; Calculate inspector workload
(define-read-only (get-inspector-workload (inspector-id principal))
  (match (map-get? inspector-performance { inspector-id: inspector-id })
    performance-info (get audits-this-period performance-info)
    u0
  )
)

;; Check if audit manager is authorized
(define-read-only (is-audit-manager-authorized (manager principal))
  (default-to false (map-get? authorized-audit-managers manager))
)

;; Get next counter values
(define-read-only (get-next-audit-id)
  (var-get next-audit-id)
)

(define-read-only (get-next-finding-id)
  (var-get next-finding-id)
)

(define-read-only (get-next-history-id)
  (var-get next-history-id)
)

;; Get audit summary for facility
(define-read-only (get-facility-audit-summary (facility-id (string-ascii 30)))
  (match (map-get? registered-facilities { facility-id: facility-id })
    facility-info
    (some {
      facility-name: (get name facility-info),
      current-compliance-score: (get compliance-score facility-info),
      last-audit-date: (get last-audit-date facility-info),
      facility-type: (get facility-type facility-info),
      is-active: (get is-active facility-info)
    })
    none
  )
)