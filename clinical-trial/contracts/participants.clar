;; Clinical Trial Participant Registry Smart Contract
;; A robust system for managing clinical trial participants with comprehensive features

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-trial-not-active (err u105))
(define-constant err-already-enrolled (err u106))
(define-constant err-not-enrolled (err u107))
(define-constant err-invalid-data (err u108))

;; Data Variables
(define-data-var trial-counter uint u0)
(define-data-var participant-counter uint u0)

;; Trial status types
(define-constant status-active u1)
(define-constant status-paused u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; Participant enrollment status
(define-constant enrolled u1)
(define-constant withdrawn u2)
(define-constant completed u3)
(define-constant screened-out u4)

;; Data Maps
(define-map trials
    { trial-id: uint }
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        principal-investigator: principal,
        start-block: uint,
        end-block: uint,
        status: uint,
        max-participants: uint,
        current-participants: uint,
        created-at: uint
    }
)

(define-map participants
    { participant-id: uint }
    {
        wallet: principal,
        age: uint,
        enrollment-date: uint,
        consent-hash: (string-ascii 64),
        medical-record-hash: (string-ascii 64),
        is-active: bool
    }
)

(define-map trial-enrollments
    { trial-id: uint, participant-id: uint }
    {
        enrollment-status: uint,
        enrolled-at: uint,
        updated-at: uint,
        notes-hash: (string-ascii 64)
    }
)

(define-map participant-trials
    { wallet: principal, trial-id: uint }
    { participant-id: uint, enrolled: bool }
)

(define-map trial-investigators
    { trial-id: uint, investigator: principal }
    { authorized: bool, added-at: uint }
)

(define-map participant-wallet-to-id
    { wallet: principal }
    { participant-id: uint }
)

;; Authorization check
(define-private (is-contract-owner)
    (is-eq tx-sender contract-owner)
)

(define-private (is-trial-investigator (trial-id uint) (investigator principal))
    (match (map-get? trial-investigators { trial-id: trial-id, investigator: investigator })
        entry (get authorized entry)
        false
    )
)

(define-private (is-principal-investigator (trial-id uint))
    (match (map-get? trials { trial-id: trial-id })
        trial (is-eq tx-sender (get principal-investigator trial))
        false
    )
)

(define-private (can-manage-trial (trial-id uint))
    (or (is-contract-owner)
        (is-principal-investigator trial-id)
        (is-trial-investigator trial-id tx-sender))
)

;; Read-only functions
(define-read-only (get-trial (trial-id uint))
    (ok (map-get? trials { trial-id: trial-id }))
)

(define-read-only (get-participant (participant-id uint))
    (ok (map-get? participants { participant-id: participant-id }))
)

(define-read-only (get-enrollment (trial-id uint) (participant-id uint))
    (ok (map-get? trial-enrollments { trial-id: trial-id, participant-id: participant-id }))
)

(define-read-only (get-trial-counter)
    (ok (var-get trial-counter))
)

(define-read-only (get-participant-counter)
    (ok (var-get participant-counter))
)

(define-read-only (is-participant-enrolled (trial-id uint) (wallet principal))
    (match (map-get? participant-wallet-to-id { wallet: wallet })
        id-entry (match (map-get? trial-enrollments 
                         { trial-id: trial-id, participant-id: (get participant-id id-entry) })
                    enrollment (is-eq (get enrollment-status enrollment) enrolled)
                    false)
        false
    )
)

(define-read-only (get-participant-by-wallet (wallet principal))
    (match (map-get? participant-wallet-to-id { wallet: wallet })
        id-entry (ok (map-get? participants { participant-id: (get participant-id id-entry) }))
        (ok none)
    )
)

;; Public functions - Trial Management
(define-public (create-trial 
    (name (string-ascii 100))
    (description (string-ascii 500))
    (start-block uint)
    (end-block uint)
    (max-participants uint))
    (let
        (
            (new-trial-id (+ (var-get trial-counter) u1))
        )
        (asserts! (> max-participants u0) err-invalid-data)
        (asserts! (> end-block start-block) err-invalid-data)
        
        (map-set trials
            { trial-id: new-trial-id }
            {
                name: name,
                description: description,
                principal-investigator: tx-sender,
                start-block: start-block,
                end-block: end-block,
                status: status-active,
                max-participants: max-participants,
                current-participants: u0,
                created-at: block-height
            }
        )
        
        (map-set trial-investigators
            { trial-id: new-trial-id, investigator: tx-sender }
            { authorized: true, added-at: block-height }
        )
        
        (var-set trial-counter new-trial-id)
        (ok new-trial-id)
    )
)

(define-public (update-trial-status (trial-id uint) (new-status uint))
    (let
        (
            (trial (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found))
        )
        (asserts! (can-manage-trial trial-id) err-unauthorized)
        (asserts! (<= new-status status-cancelled) err-invalid-status)
        
        (map-set trials
            { trial-id: trial-id }
            (merge trial { status: new-status })
        )
        (ok true)
    )
)

(define-public (add-investigator (trial-id uint) (investigator principal))
    (begin
        (asserts! (is-principal-investigator trial-id) err-unauthorized)
        (asserts! (is-some (map-get? trials { trial-id: trial-id })) err-not-found)
        
        (map-set trial-investigators
            { trial-id: trial-id, investigator: investigator }
            { authorized: true, added-at: block-height }
        )
        (ok true)
    )
)

;; Public functions - Participant Management
(define-public (register-participant 
    (age uint)
    (consent-hash (string-ascii 64))
    (medical-record-hash (string-ascii 64)))
    (let
        (
            (new-participant-id (+ (var-get participant-counter) u1))
        )
        (asserts! (is-none (map-get? participant-wallet-to-id { wallet: tx-sender })) 
                  err-already-exists)
        (asserts! (> age u0) err-invalid-data)
        
        (map-set participants
            { participant-id: new-participant-id }
            {
                wallet: tx-sender,
                age: age,
                enrollment-date: block-height,
                consent-hash: consent-hash,
                medical-record-hash: medical-record-hash,
                is-active: true
            }
        )
        
        (map-set participant-wallet-to-id
            { wallet: tx-sender }
            { participant-id: new-participant-id }
        )
        
        (var-set participant-counter new-participant-id)
        (ok new-participant-id)
    )
)

(define-public (enroll-participant (trial-id uint) (participant-id uint))
    (let
        (
            (trial (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found))
            (participant (unwrap! (map-get? participants { participant-id: participant-id }) 
                         err-not-found))
        )
        (asserts! (can-manage-trial trial-id) err-unauthorized)
        (asserts! (is-eq (get status trial) status-active) err-trial-not-active)
        (asserts! (< (get current-participants trial) (get max-participants trial)) 
                  err-invalid-data)
        (asserts! (is-none (map-get? trial-enrollments 
                           { trial-id: trial-id, participant-id: participant-id })) 
                  err-already-enrolled)
        
        (map-set trial-enrollments
            { trial-id: trial-id, participant-id: participant-id }
            {
                enrollment-status: enrolled,
                enrolled-at: block-height,
                updated-at: block-height,
                notes-hash: ""
            }
        )
        
        (map-set participant-trials
            { wallet: (get wallet participant), trial-id: trial-id }
            { participant-id: participant-id, enrolled: true }
        )
        
        (map-set trials
            { trial-id: trial-id }
            (merge trial { current-participants: (+ (get current-participants trial) u1) })
        )
        
        (ok true)
    )
)

(define-public (update-enrollment-status 
    (trial-id uint) 
    (participant-id uint) 
    (new-status uint)
    (notes-hash (string-ascii 64)))
    (let
        (
            (enrollment (unwrap! (map-get? trial-enrollments 
                                  { trial-id: trial-id, participant-id: participant-id }) 
                        err-not-enrolled))
            (trial (unwrap! (map-get? trials { trial-id: trial-id }) err-not-found))
        )
        (asserts! (can-manage-trial trial-id) err-unauthorized)
        (asserts! (<= new-status screened-out) err-invalid-status)
        
        (map-set trial-enrollments
            { trial-id: trial-id, participant-id: participant-id }
            (merge enrollment {
                enrollment-status: new-status,
                updated-at: block-height,
                notes-hash: notes-hash
            })
        )
        
        (if (or (is-eq new-status withdrawn) (is-eq new-status screened-out))
            (map-set trials
                { trial-id: trial-id }
                (merge trial { current-participants: (- (get current-participants trial) u1) })
            )
            true
        )
        
        (ok true)
    )
)

(define-public (update-participant-data 
    (participant-id uint)
    (consent-hash (string-ascii 64))
    (medical-record-hash (string-ascii 64)))
    (let
        (
            (participant (unwrap! (map-get? participants { participant-id: participant-id }) 
                         err-not-found))
        )
        (asserts! (is-eq tx-sender (get wallet participant)) err-unauthorized)
        
        (map-set participants
            { participant-id: participant-id }
            (merge participant {
                consent-hash: consent-hash,
                medical-record-hash: medical-record-hash
            })
        )
        (ok true)
    )
)

(define-public (deactivate-participant (participant-id uint))
    (let
        (
            (participant (unwrap! (map-get? participants { participant-id: participant-id }) 
                         err-not-found))
        )
        (asserts! (or (is-contract-owner) 
                     (is-eq tx-sender (get wallet participant))) 
                  err-unauthorized)
        
        (map-set participants
            { participant-id: participant-id }
            (merge participant { is-active: false })
        )
        (ok true)
    )
)