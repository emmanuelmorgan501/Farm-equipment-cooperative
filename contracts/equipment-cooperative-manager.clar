;; Equipment Cooperative Manager Contract
;; Manages joint equipment ownership, scheduling, maintenance, and cost allocation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-no-shares (err u103))
(define-constant err-schedule-conflict (err u104))
(define-constant err-insufficient-shares (err u105))
(define-constant err-invalid-time (err u106))

;; Data Variables
(define-data-var equipment-nonce uint u0)
(define-data-var reservation-nonce uint u0)
(define-data-var maintenance-nonce uint u0)

;; Data Maps

;; Equipment Registry
(define-map equipment
    { equipment-id: uint }
    {
        name: (string-ascii 200),
        total-shares: uint,
        shares-sold: uint,
        purchase-price: uint,
        total-usage-hours: uint,
        status: (string-ascii 20),
        registered-at: uint
    }
)

;; Ownership Shares
(define-map ownership-shares
    { equipment-id: uint, owner: principal }
    {
        shares-owned: uint,
        total-usage-hours: uint,
        total-costs-paid: uint
    }
)

;; Usage Reservations
(define-map reservations
    { reservation-id: uint }
    {
        equipment-id: uint,
        farmer: principal,
        start-time: uint,
        duration-hours: uint,
        end-time: uint,
        status: (string-ascii 20),
        actual-usage: uint
    }
)

;; Maintenance Records
(define-map maintenance-records
    { maintenance-id: uint }
    {
        equipment-id: uint,
        maintenance-type: (string-ascii 100),
        cost: uint,
        performed-at: uint,
        performed-by: principal,
        notes: (string-ascii 300)
    }
)

;; Cost Allocations
(define-map cost-allocations
    { equipment-id: uint, allocation-id: uint }
    {
        total-cost: uint,
        allocated-at: uint,
        cost-type: (string-ascii 50)
    }
)

;; Read-Only Functions

(define-read-only (get-equipment (equipment-id uint))
    (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-ownership (equipment-id uint) (owner principal))
    (map-get? ownership-shares { equipment-id: equipment-id, owner: owner })
)

(define-read-only (get-reservation (reservation-id uint))
    (map-get? reservations { reservation-id: reservation-id })
)

(define-read-only (get-maintenance-record (maintenance-id uint))
    (map-get? maintenance-records { maintenance-id: maintenance-id })
)

;; Public Functions

;; Register Equipment
(define-public (register-equipment (name (string-ascii 200)) (total-shares uint) (purchase-price uint))
    (let
        (
            (equipment-id (+ (var-get equipment-nonce) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> total-shares u0) err-insufficient-shares)
        (map-set equipment
            { equipment-id: equipment-id }
            {
                name: name,
                total-shares: total-shares,
                shares-sold: u0,
                purchase-price: purchase-price,
                total-usage-hours: u0,
                status: "available",
                registered-at: block-height
            }
        )
        (var-set equipment-nonce equipment-id)
        (ok equipment-id)
    )
)

;; Purchase Share
(define-public (purchase-share (equipment-id uint) (num-shares uint))
    (let
        (
            (equip (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
            (existing-ownership (default-to { shares-owned: u0, total-usage-hours: u0, total-costs-paid: u0 }
                (map-get? ownership-shares { equipment-id: equipment-id, owner: tx-sender })))
        )
        (asserts! (> num-shares u0) err-insufficient-shares)
        (asserts! (<= (+ (get shares-sold equip) num-shares) (get total-shares equip)) err-insufficient-shares)
        (map-set ownership-shares
            { equipment-id: equipment-id, owner: tx-sender }
            {
                shares-owned: (+ (get shares-owned existing-ownership) num-shares),
                total-usage-hours: (get total-usage-hours existing-ownership),
                total-costs-paid: (get total-costs-paid existing-ownership)
            }
        )
        (map-set equipment
            { equipment-id: equipment-id }
            (merge equip { shares-sold: (+ (get shares-sold equip) num-shares) })
        )
        (ok true)
    )
)

;; Schedule Usage
(define-public (schedule-usage (equipment-id uint) (start-time uint) (duration-hours uint))
    (let
        (
            (reservation-id (+ (var-get reservation-nonce) u1))
            (equip (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
            (ownership (unwrap! (map-get? ownership-shares { equipment-id: equipment-id, owner: tx-sender }) err-no-shares))
            (end-time (+ start-time duration-hours))
        )
        (asserts! (> (get shares-owned ownership) u0) err-no-shares)
        (asserts! (> duration-hours u0) err-invalid-time)
        (asserts! (is-eq (get status equip) "available") err-schedule-conflict)
        (map-set reservations
            { reservation-id: reservation-id }
            {
                equipment-id: equipment-id,
                farmer: tx-sender,
                start-time: start-time,
                duration-hours: duration-hours,
                end-time: end-time,
                status: "scheduled",
                actual-usage: u0
            }
        )
        (var-set reservation-nonce reservation-id)
        (ok reservation-id)
    )
)

;; Complete Usage
(define-public (complete-usage (reservation-id uint) (actual-hours uint))
    (let
        (
            (reservation (unwrap! (map-get? reservations { reservation-id: reservation-id }) err-not-found))
            (equip (unwrap! (map-get? equipment { equipment-id: (get equipment-id reservation) }) err-not-found))
            (ownership (unwrap! (map-get? ownership-shares 
                { equipment-id: (get equipment-id reservation), owner: tx-sender }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get farmer reservation)) err-unauthorized)
        (asserts! (is-eq (get status reservation) "scheduled") err-unauthorized)
        (map-set reservations
            { reservation-id: reservation-id }
            (merge reservation { status: "completed", actual-usage: actual-hours })
        )
        (map-set equipment
            { equipment-id: (get equipment-id reservation) }
            (merge equip { total-usage-hours: (+ (get total-usage-hours equip) actual-hours) })
        )
        (map-set ownership-shares
            { equipment-id: (get equipment-id reservation), owner: tx-sender }
            (merge ownership { total-usage-hours: (+ (get total-usage-hours ownership) actual-hours) })
        )
        (ok true)
    )
)

;; Record Maintenance
(define-public (record-maintenance (equipment-id uint) (maintenance-type (string-ascii 100)) 
                                   (cost uint) (notes (string-ascii 300)))
    (let
        (
            (maintenance-id (+ (var-get maintenance-nonce) u1))
            (equip (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
            (ownership (unwrap! (map-get? ownership-shares { equipment-id: equipment-id, owner: tx-sender }) err-not-found))
        )
        (asserts! (> (get shares-owned ownership) u0) err-no-shares)
        (map-set maintenance-records
            { maintenance-id: maintenance-id }
            {
                equipment-id: equipment-id,
                maintenance-type: maintenance-type,
                cost: cost,
                performed-at: block-height,
                performed-by: tx-sender,
                notes: notes
            }
        )
        (var-set maintenance-nonce maintenance-id)
        (ok maintenance-id)
    )
)

;; Allocate Costs
(define-public (allocate-costs (equipment-id uint) (total-cost uint) (cost-type (string-ascii 50)))
    (let
        (
            (equip (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok true)
    )
)
