;; recreation-registrar
;; Manages recreation program registration with facility booking and enrollment tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-program-full (err u105))
(define-constant err-already-registered (err u106))
(define-constant err-facility-unavailable (err u107))

;; Data Variables
(define-data-var program-counter uint u0)
(define-data-var registration-counter uint u0)
(define-data-var facility-counter uint u0)
(define-data-var booking-counter uint u0)

;; Data Maps
(define-map programs
  uint
  {
    program-name: (string-ascii 100),
    description: (string-utf8 500),
    capacity: uint,
    current-enrollment: uint,
    fee: uint,
    start-date: uint,
    end-date: uint,
    active: bool,
    created-at: uint
  }
)

(define-map registrations
  uint
  {
    program-id: uint,
    participant: principal,
    registration-date: uint,
    status: (string-ascii 20),
    payment-confirmed: bool,
    waitlist-position: (optional uint)
  }
)

(define-map facilities
  uint
  {
    facility-name: (string-ascii 100),
    facility-type: (string-ascii 50),
    capacity: uint,
    hourly-rate: uint,
    available: bool,
    created-at: uint
  }
)

(define-map facility-bookings
  uint
  {
    facility-id: uint,
    booked-by: principal,
    start-time: uint,
    end-time: uint,
    purpose: (string-ascii 200),
    payment-confirmed: bool,
    created-at: uint
  }
)

(define-map participant-enrollments
  principal
  (list 50 uint)
)

(define-map program-waitlist
  uint
  (list 100 principal)
)

(define-map authorized-staff principal bool)

;; Authorization Functions
(define-public (add-staff (staff principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-staff staff true))
  )
)

(define-public (remove-staff (staff principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-staff staff))
  )
)

(define-read-only (is-staff (user principal))
  (default-to false (map-get? authorized-staff user))
)

;; Program Management Functions
(define-public (create-program (program-name (string-ascii 100))
                                (description (string-utf8 500))
                                (capacity uint)
                                (fee uint)
                                (start-date uint)
                                (end-date uint))
  (let
    (
      (program-id (+ (var-get program-counter) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-staff tx-sender)) err-unauthorized)
    (asserts! (> capacity u0) err-invalid-input)
    (asserts! (> (len program-name) u0) err-invalid-input)
    (asserts! (< start-date end-date) err-invalid-input)
    
    (map-set programs program-id {
      program-name: program-name,
      description: description,
      capacity: capacity,
      current-enrollment: u0,
      fee: fee,
      start-date: start-date,
      end-date: end-date,
      active: true,
      created-at: block-height
    })
    
    (var-set program-counter program-id)
    (ok program-id)
  )
)

(define-public (update-program-status (program-id uint) (active bool))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-staff tx-sender)) err-unauthorized)
    
    (ok (map-set programs program-id (merge program {active: active})))
  )
)

(define-read-only (get-program (program-id uint))
  (map-get? programs program-id)
)

;; Registration Functions
(define-public (register-for-program (program-id uint))
  (let
    (
      (registration-id (+ (var-get registration-counter) u1))
      (program (unwrap! (map-get? programs program-id) err-not-found))
      (participant-history (default-to (list) (map-get? participant-enrollments tx-sender)))
      (current-waitlist (default-to (list) (map-get? program-waitlist program-id)))
    )
    (asserts! (get active program) err-invalid-input)
    
    ;; Check if at capacity
    (if (>= (get current-enrollment program) (get capacity program))
      ;; Add to waitlist
      (begin
        (map-set registrations registration-id {
          program-id: program-id,
          participant: tx-sender,
          registration-date: block-height,
          status: "waitlist",
          payment-confirmed: false,
          waitlist-position: (some (len current-waitlist))
        })
        
        (map-set program-waitlist program-id
          (unwrap! (as-max-len? (append current-waitlist tx-sender) u100) err-program-full))
      )
      ;; Register directly
      (begin
        (map-set registrations registration-id {
          program-id: program-id,
          participant: tx-sender,
          registration-date: block-height,
          status: "registered",
          payment-confirmed: false,
          waitlist-position: none
        })
        
        (map-set programs program-id
          (merge program {current-enrollment: (+ (get current-enrollment program) u1)}))
      )
    )
    
    (map-set participant-enrollments tx-sender
      (unwrap! (as-max-len? (append participant-history registration-id) u50) err-invalid-input))
    
    (var-set registration-counter registration-id)
    (ok registration-id)
  )
)

(define-public (confirm-payment (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-staff tx-sender)
                  (is-eq tx-sender (get participant registration))) err-unauthorized)
    
    (ok (map-set registrations registration-id
      (merge registration {payment-confirmed: true})))
  )
)

(define-public (cancel-registration (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) err-not-found))
      (program (unwrap! (map-get? programs (get program-id registration)) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get participant registration))
                  (is-eq tx-sender contract-owner)
                  (is-staff tx-sender)) err-unauthorized)
    
    (if (is-eq (get status registration) "registered")
      (map-set programs (get program-id registration)
        (merge program {current-enrollment: (- (get current-enrollment program) u1)}))
      true
    )
    
    (ok (map-set registrations registration-id
      (merge registration {status: "cancelled"})))
  )
)

(define-read-only (get-registration (registration-id uint))
  (map-get? registrations registration-id)
)

(define-read-only (get-participant-enrollments (participant principal))
  (map-get? participant-enrollments participant)
)

;; Facility Management Functions
(define-public (create-facility (facility-name (string-ascii 100))
                                 (facility-type (string-ascii 50))
                                 (capacity uint)
                                 (hourly-rate uint))
  (let
    (
      (facility-id (+ (var-get facility-counter) u1))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-staff tx-sender)) err-unauthorized)
    (asserts! (> (len facility-name) u0) err-invalid-input)
    (asserts! (> capacity u0) err-invalid-input)
    
    (map-set facilities facility-id {
      facility-name: facility-name,
      facility-type: facility-type,
      capacity: capacity,
      hourly-rate: hourly-rate,
      available: true,
      created-at: block-height
    })
    
    (var-set facility-counter facility-id)
    (ok facility-id)
  )
)

(define-public (book-facility (facility-id uint)
                               (start-time uint)
                               (end-time uint)
                               (purpose (string-ascii 200)))
  (let
    (
      (booking-id (+ (var-get booking-counter) u1))
      (facility (unwrap! (map-get? facilities facility-id) err-not-found))
    )
    (asserts! (get available facility) err-facility-unavailable)
    (asserts! (< start-time end-time) err-invalid-input)
    (asserts! (> start-time block-height) err-invalid-input)
    
    (map-set facility-bookings booking-id {
      facility-id: facility-id,
      booked-by: tx-sender,
      start-time: start-time,
      end-time: end-time,
      purpose: purpose,
      payment-confirmed: false,
      created-at: block-height
    })
    
    (var-set booking-counter booking-id)
    (ok booking-id)
  )
)

(define-public (confirm-booking-payment (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? facility-bookings booking-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-staff tx-sender)
                  (is-eq tx-sender (get booked-by booking))) err-unauthorized)
    
    (ok (map-set facility-bookings booking-id
      (merge booking {payment-confirmed: true})))
  )
)

(define-read-only (get-facility (facility-id uint))
  (map-get? facilities facility-id)
)

(define-read-only (get-booking (booking-id uint))
  (map-get? facility-bookings booking-id)
)

;; Counter Read Functions
(define-read-only (get-program-counter)
  (ok (var-get program-counter))
)

(define-read-only (get-registration-counter)
  (ok (var-get registration-counter))
)

(define-read-only (get-facility-counter)
  (ok (var-get facility-counter))
)

(define-read-only (get-booking-counter)
  (ok (var-get booking-counter))
)


;; title: recreation-registrar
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

