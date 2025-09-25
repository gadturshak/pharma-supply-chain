;; Product Registry Contract for Pharmaceutical Supply Chain Tracking
;; This contract manages product registration, batch creation, and quality tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-product (err u103))
(define-constant err-batch-exists (err u104))
(define-constant err-invalid-batch (err u105))
(define-constant err-expired-batch (err u106))
(define-constant err-quality-failed (err u107))

;; Product structure
(define-map products
  { product-id: uint }
  {
    name: (string-ascii 100),
    manufacturer: principal,
    active-ingredient: (string-ascii 50),
    dosage: (string-ascii 30),
    form: (string-ascii 20),
    ndc-number: (string-ascii 20),
    approval-date: uint,
    is-active: bool,
    created-at: uint,
    created-by: principal
  }
)

;; Batch structure
(define-map batches
  { batch-id: (string-ascii 20) }
  {
    product-id: uint,
    manufacturing-date: uint,
    expiry-date: uint,
    quantity: uint,
    lot-number: (string-ascii 30),
    quality-grade: (string-ascii 1),
    temperature-range: (string-ascii 20),
    storage-requirements: (string-ascii 100),
    manufacturer: principal,
    is-recalled: bool,
    created-at: uint
  }
)

;; Quality test results
(define-map quality-tests
  { test-id: uint }
  {
    batch-id: (string-ascii 20),
    test-type: (string-ascii 30),
    test-date: uint,
    result: (string-ascii 10),
    inspector: principal,
    notes: (string-ascii 200),
    created-at: uint
  }
)

;; Counters
(define-data-var next-product-id uint u1)
(define-data-var next-test-id uint u1)

;; Authorized manufacturers
(define-map authorized-manufacturers principal bool)

;; Product count by manufacturer
(define-map manufacturer-product-count principal uint)

;; Initialize contract owner as authorized manufacturer
(map-set authorized-manufacturers contract-owner true)

;; Authorization functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-manufacturer (manufacturer principal))
  (default-to false (map-get? authorized-manufacturers manufacturer))
)

;; Register a new manufacturer
(define-public (register-manufacturer (manufacturer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorized-manufacturers manufacturer true))
  )
)

;; Revoke manufacturer authorization
(define-public (revoke-manufacturer (manufacturer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-delete authorized-manufacturers manufacturer))
  )
)

;; Register a new pharmaceutical product
(define-public (register-product 
  (name (string-ascii 100))
  (active-ingredient (string-ascii 50))
  (dosage (string-ascii 30))
  (form (string-ascii 20))
  (ndc-number (string-ascii 20))
  (approval-date uint)
)
  (let
    (
      (product-id (var-get next-product-id))
      (current-count (default-to u0 (map-get? manufacturer-product-count tx-sender)))
    )
    (asserts! (is-authorized-manufacturer tx-sender) err-unauthorized)
    (asserts! (> (len name) u0) err-invalid-product)
    (asserts! (> (len active-ingredient) u0) err-invalid-product)
    
    (map-set products
      { product-id: product-id }
      {
        name: name,
        manufacturer: tx-sender,
        active-ingredient: active-ingredient,
        dosage: dosage,
        form: form,
        ndc-number: ndc-number,
        approval-date: approval-date,
        is-active: true,
        created-at: stacks-block-height,
        created-by: tx-sender
      }
    )
    
    (map-set manufacturer-product-count tx-sender (+ current-count u1))
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Create a new batch for a product
(define-public (create-batch
  (batch-id (string-ascii 20))
  (product-id uint)
  (manufacturing-date uint)
  (expiry-date uint)
  (quantity uint)
  (lot-number (string-ascii 30))
  (quality-grade (string-ascii 1))
  (temperature-range (string-ascii 20))
  (storage-requirements (string-ascii 100))
)
  (let
    (
      (product-info (map-get? products { product-id: product-id }))
    )
    (asserts! (is-some product-info) err-not-found)
    (asserts! (is-eq tx-sender (get manufacturer (unwrap-panic product-info))) err-unauthorized)
    (asserts! (is-none (map-get? batches { batch-id: batch-id })) err-batch-exists)
    (asserts! (> expiry-date manufacturing-date) err-invalid-batch)
    (asserts! (> quantity u0) err-invalid-batch)
    
    (map-set batches
      { batch-id: batch-id }
      {
        product-id: product-id,
        manufacturing-date: manufacturing-date,
        expiry-date: expiry-date,
        quantity: quantity,
        lot-number: lot-number,
        quality-grade: quality-grade,
        temperature-range: temperature-range,
        storage-requirements: storage-requirements,
        manufacturer: tx-sender,
        is-recalled: false,
        created-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Add quality test result for a batch
(define-public (add-quality-test
  (batch-id (string-ascii 20))
  (test-type (string-ascii 30))
  (test-date uint)
  (result (string-ascii 10))
  (notes (string-ascii 200))
)
  (let
    (
      (test-id (var-get next-test-id))
      (batch-info (map-get? batches { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-eq tx-sender (get manufacturer (unwrap-panic batch-info))) err-unauthorized)
    
    (map-set quality-tests
      { test-id: test-id }
      {
        batch-id: batch-id,
        test-type: test-type,
        test-date: test-date,
        result: result,
        inspector: tx-sender,
        notes: notes,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-test-id (+ test-id u1))
    (ok test-id)
  )
)

;; Recall a batch
(define-public (recall-batch (batch-id (string-ascii 20)))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
    )
    (asserts! (is-some batch-info) err-not-found)
    (asserts! (is-eq tx-sender (get manufacturer (unwrap-panic batch-info))) err-unauthorized)
    
    (map-set batches
      { batch-id: batch-id }
      (merge (unwrap-panic batch-info) { is-recalled: true })
    )
    (ok true)
  )
)

;; Deactivate a product
(define-public (deactivate-product (product-id uint))
  (let
    (
      (product-info (map-get? products { product-id: product-id }))
    )
    (asserts! (is-some product-info) err-not-found)
    (asserts! (is-eq tx-sender (get manufacturer (unwrap-panic product-info))) err-unauthorized)
    
    (map-set products
      { product-id: product-id }
      (merge (unwrap-panic product-info) { is-active: false })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get product information
(define-read-only (get-product-info (product-id uint))
  (map-get? products { product-id: product-id })
)

;; Get batch details
(define-read-only (get-batch-details (batch-id (string-ascii 20)))
  (map-get? batches { batch-id: batch-id })
)

;; Get quality test results
(define-read-only (get-quality-test (test-id uint))
  (map-get? quality-tests { test-id: test-id })
)

;; Check if batch is valid (not expired, not recalled)
(define-read-only (is-batch-valid (batch-id (string-ascii 20)))
  (let
    (
      (batch-info (map-get? batches { batch-id: batch-id }))
    )
    (match batch-info
      batch-data
      (and
        (not (get is-recalled batch-data))
        (> (get expiry-date batch-data) stacks-block-height)
      )
      false
    )
  )
)

;; Check if manufacturer is authorized
(define-read-only (is-manufacturer-authorized (manufacturer principal))
  (default-to false (map-get? authorized-manufacturers manufacturer))
)

;; Get manufacturer product count
(define-read-only (get-manufacturer-product-count (manufacturer principal))
  (default-to u0 (map-get? manufacturer-product-count manufacturer))
)

;; Get next product ID
(define-read-only (get-next-product-id)
  (var-get next-product-id)
)

;; Get next test ID
(define-read-only (get-next-test-id)
  (var-get next-test-id)
)

;; Verify product authenticity by checking product and batch data
(define-read-only (verify-product-authenticity (product-id uint) (batch-id (string-ascii 20)))
  (let
    (
      (product-info (map-get? products { product-id: product-id }))
      (batch-info (map-get? batches { batch-id: batch-id }))
    )
    (match product-info
      product-data
      (match batch-info
        batch-data
        (and
          (is-eq (get product-id batch-data) product-id)
          (get is-active product-data)
          (not (get is-recalled batch-data))
          (> (get expiry-date batch-data) stacks-block-height)
        )
        false
      )
      false
    )
  )
)


;; title: product-registry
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

