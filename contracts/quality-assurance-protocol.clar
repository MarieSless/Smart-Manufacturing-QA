;; On-Chain Quality Assurance Protocol
;; This contract handles the creation and management of non-fungible Quality Assurance (QA) certificates
;; for batches of manufactured products in the plastics and rubber industry.
;; Certified inspectors mint QA certificates, which can be transferred to product buyers.

;; --- SIP-009 NFT Trait ---
(define-trait nft-trait
  (
    (transfer (uint principal principal) (response bool uint))
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-utf8 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
  )
)

(define-non-fungible-token qa-certificate uint)

;; --- Constants and Errors ---
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INSPECTOR_NOT_FOUND (err u101))
(define-constant ERR_INSPECTOR_ALREADY_EXISTS (err u102))
(define-constant ERR_CERTIFICATE_NOT_FOUND (err u103))
(define-constant ERR_INVALID_BATCH_ID (err u104))
(define-constant ERR_INSPECTOR_DEACTIVATED (err u105))
(define-constant ERR_NOT_OWNER (err u106))

;; --- Data Maps and Variables ---
(define-data-var last-cert-id uint u0)
(define-data-var last-inspector-id uint u0)

;; Stores information about certified QA inspectors
(define-map inspectors 
  uint 
  {
    id: uint,
    inspector-principal: principal,
    name: (string-ascii 64),
    is-active: bool
  }
)

;; Maps principal to inspector ID for quick lookup
(define-map principal-to-inspector-id principal uint)

;; Stores the detailed metadata for each QA certificate
(define-map certificate-metadata 
  uint 
  {
    batch-id: (string-ascii 40),
    product-type: (string-ascii 32),
    inspection-date: uint,
    test-results-hash: (buff 32),
    inspector-id: uint
  }
)

;; --- Private Helper Functions ---

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

;; Check if inspector exists and is active
(define-private (is-active-inspector (inspector-id uint))
  (match (map-get? inspectors inspector-id)
    inspector (get is-active inspector)
    false
  )
)

;; --- Admin Functions ---

;; Add a new QA inspector
(define-public (add-inspector (new-inspector-principal principal) (name (string-ascii 64)))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? principal-to-inspector-id new-inspector-principal)) ERR_INSPECTOR_ALREADY_EXISTS)
    (let 
      (
        (inspector-id (+ (var-get last-inspector-id) u1))
      )
      (map-set inspectors inspector-id {
        id: inspector-id,
        inspector-principal: new-inspector-principal,
        name: name,
        is-active: true
      })
      (map-set principal-to-inspector-id new-inspector-principal inspector-id)
      (var-set last-inspector-id inspector-id)
      (ok inspector-id)
    )
  )
)

;; Deactivate or reactivate an inspector
(define-public (set-inspector-active-status (inspector-id uint) (is-active bool))
  (let 
    (
      (inspector (unwrap! (map-get? inspectors inspector-id) ERR_INSPECTOR_NOT_FOUND))
    )
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (map-set inspectors inspector-id (merge inspector { is-active: is-active }))
    (ok true)
  )
)

;; --- Core Functions ---

;; Mint a new QA Certificate (only callable by a certified, active inspector)
(define-public (mint-qa-certificate 
  (manufacturer principal) 
  (batch-id (string-ascii 40)) 
  (product-type (string-ascii 32)) 
  (test-results-hash (buff 32))
)
  (let 
    (
      (inspector-id (unwrap! (map-get? principal-to-inspector-id tx-sender) ERR_UNAUTHORIZED))
      (inspector (unwrap! (map-get? inspectors inspector-id) ERR_INSPECTOR_NOT_FOUND))
      (cert-id (+ (var-get last-cert-id) u1))
    )
    (asserts! (get is-active inspector) ERR_INSPECTOR_DEACTIVATED)
    (asserts! (> (len batch-id) u0) ERR_INVALID_BATCH_ID)

    (try! (nft-mint? qa-certificate cert-id manufacturer))
    (map-set certificate-metadata cert-id {
      batch-id: batch-id,
      product-type: product-type,
      inspection-date: block-height,
      test-results-hash: test-results-hash,
      inspector-id: inspector-id
    })
    (var-set last-cert-id cert-id)
    (print { 
      event: "qa-certificate-minted", 
      certificate-id: cert-id, 
      manufacturer: manufacturer,
      batch-id: batch-id,
      inspector-id: inspector-id
    })
    (ok cert-id)
  )
)

;; --- Read-Only Functions ---

;; Get all details for a given QA certificate
(define-read-only (get-certificate-details (cert-id uint))
  (map-get? certificate-metadata cert-id)
)

;; Get all details for a given inspector
(define-read-only (get-inspector-details (inspector-id uint))
  (map-get? inspectors inspector-id)
)

;; Get inspector ID for a principal
(define-read-only (get-inspector-id (inspector-principal principal))
  (map-get? principal-to-inspector-id inspector-principal)
)

;; Verify the authenticity and details of a certificate
(define-read-only (verify-certificate (cert-id uint))
  (match (map-get? certificate-metadata cert-id)
    cert-meta
      (match (map-get? inspectors (get inspector-id cert-meta))
        inspector
          (ok {
            certificate: cert-meta,
            inspector: inspector,
            owner: (nft-get-owner? qa-certificate cert-id)
          })
        ERR_INSPECTOR_NOT_FOUND
      )
    ERR_CERTIFICATE_NOT_FOUND
  )
)

;; Check if a certificate exists
(define-read-only (certificate-exists (cert-id uint))
  (is-some (nft-get-owner? qa-certificate cert-id))
)

;; --- SIP-009 NFT Trait Implementation ---

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR_NOT_OWNER)
    (asserts! (is-eq (some sender) (nft-get-owner? qa-certificate token-id)) ERR_NOT_OWNER)
    (try! (nft-transfer? qa-certificate token-id sender recipient))
    (print {
      event: "qa-certificate-transferred",
      token-id: token-id,
      sender: sender,
      recipient: recipient
    })
    (ok true)
  )
)

(define-read-only (get-last-token-id)
  (ok (var-get last-cert-id))
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? qa-certificate token-id))
)