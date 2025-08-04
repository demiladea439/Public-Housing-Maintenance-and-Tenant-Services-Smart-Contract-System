;; Community Services Coordination Contract
;; Connects residents with social services, job training, and healthcare

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-SERVICE-NOT-FOUND (err u600))
(define-constant ERR-ALREADY-ENROLLED (err u601))
(define-constant ERR-PROGRAM-FULL (err u602))
(define-constant ERR-NOT-ENROLLED (err u603))

;; Data Variables
(define-data-var next-service-id uint u1)
(define-data-var next-enrollment-id uint u1)
(define-data-var total-services uint u0)

;; Data Maps
(define-map community-services uint {
  service-name: (string-ascii 100),
  service-type: (string-ascii 50),
  provider: (string-ascii 100),
  description: (string-ascii 200),
  capacity: uint,
  current-enrollment: uint,
  eligibility-requirements: (string-ascii 200),
  status: (string-ascii 20),
  contact-info: (string-ascii 100)
})

(define-map service-enrollments uint {
  resident: principal,
  service-id: uint,
  enrollment-date: uint,
  status: (string-ascii 20),
  completion-date: (optional uint),
  outcome: (optional (string-ascii 100)),
  satisfaction-rating: (optional uint)
})

(define-map resident-services principal (list 20 uint))
(define-map service-participants uint (list 100 uint))
(define-map service-outcomes uint {
  total-enrolled: uint,
  completed: uint,
  dropped-out: uint,
  average-satisfaction: uint
})

(define-map authorized-staff principal bool)

;; Authorization Functions
(define-private (is-authorized (user principal))
  (or (is-eq user CONTRACT-OWNER)
      (default-to false (map-get? authorized-staff user))))

(define-public (add-authorized-staff (staff principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (ok (map-set authorized-staff staff true))))

;; Utility Functions
(define-private (is-already-enrolled (resident principal) (service-id uint))
  (let ((resident-enrollments (default-to (list) (map-get? resident-services resident))))
    (is-some (index-of resident-enrollments service-id))))

;; Core Functions
(define-public (add-community-service
  (service-name (string-ascii 100))
  (service-type (string-ascii 50))
  (provider (string-ascii 100))
  (description (string-ascii 200))
  (capacity uint)
  (eligibility-requirements (string-ascii 200))
  (contact-info (string-ascii 100)))
  (let ((service-id (var-get next-service-id)))
    (begin
      (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED)
      (asserts! (> (len service-name) u0) ERR-INVALID-INPUT)
      (asserts! (> (len provider) u0) ERR-INVALID-INPUT)
      (asserts! (> capacity u0) ERR-INVALID-INPUT)

      (map-set community-services service-id {
        service-name: service-name,
        service-type: service-type,
        provider: provider,
        description: description,
        capacity: capacity,
        current-enrollment: u0,
        eligibility-requirements: eligibility-requirements,
        status: "available",
        contact-info: contact-info
      })

      (map-set service-outcomes service-id {
        total-enrolled: u0,
        completed: u0,
        dropped-out: u0,
        average-satisfaction: u0
      })

      (var-set next-service-id (+ service-id u1))
      (var-set total-services (+ (var-get total-services) u1))

      (ok service-id))))

(define-public (enroll-in-service (service-id uint))
  (let ((service (unwrap! (map-get? community-services service-id) ERR-SERVICE-NOT-FOUND))
        (enrollment-id (var-get next-enrollment-id)))
    (begin
      (asserts! (not (is-already-enrolled tx-sender service-id)) ERR-ALREADY-ENROLLED)
      (asserts! (< (get current-enrollment service) (get capacity service)) ERR-PROGRAM-FULL)
      (asserts! (is-eq (get status service) "available") ERR-INVALID-INPUT)

      (map-set service-enrollments enrollment-id {
        resident: tx-sender,
        service-id: service-id,
        enrollment-date: block-height,
        status: "enrolled",
        completion-date: none,
        outcome: none,
        satisfaction-rating: none
      })

      (let ((current-services (default-to (list) (map-get? resident-services tx-sender))))
        (map-set resident-services tx-sender
          (unwrap! (as-max-len? (append current-services enrollment-id) u20) ERR-INVALID-INPUT)))

      (let ((current-participants (default-to (list) (map-get? service-participants service-id))))
        (map-set service-participants service-id
          (unwrap! (as-max-len? (append current-participants enrollment-id) u100) ERR-INVALID-INPUT)))

      (map-set community-services service-id
        (merge service { current-enrollment: (+ (get current-enrollment service) u1) }))

      (let ((outcomes (unwrap! (map-get? service-outcomes service-id) ERR-SERVICE-NOT-FOUND)))
        (map-set service-outcomes service-id
          (merge outcomes { total-enrolled: (+ (get total-enrolled outcomes) u1) })))

      (var-set next-enrollment-id (+ enrollment-id u1))

      (ok enrollment-id))))

(define-public (complete-service (enrollment-id uint) (outcome (string-ascii 100)) (satisfaction-rating uint))
  (let ((enrollment (unwrap! (map-get? service-enrollments enrollment-id) ERR-NOT-FOUND)))
    (begin
      (asserts! (is-eq tx-sender (get resident enrollment)) ERR-UNAUTHORIZED)
      (asserts! (is-eq (get status enrollment) "enrolled") ERR-INVALID-INPUT)
      (asserts! (> (len outcome) u0) ERR-INVALID-INPUT)
      (asserts! (and (>= satisfaction-rating u1) (<= satisfaction-rating u5)) ERR-INVALID-INPUT)

      (map-set service-enrollments enrollment-id
        (merge enrollment {
          status: "completed",
          completion-date: (some block-height),
          outcome: (some outcome),
          satisfaction-rating: (some satisfaction-rating)
        }))

      (let ((service-id (get service-id enrollment))
            (service (unwrap! (map-get? community-services service-id) ERR-SERVICE-NOT-FOUND))
            (outcomes (unwrap! (map-get? service-outcomes service-id) ERR-SERVICE-NOT-FOUND)))
        (begin
          (map-set community-services service-id
            (merge service { current-enrollment: (- (get current-enrollment service) u1) }))

          (map-set service-outcomes service-id
            (merge outcomes { completed: (+ (get completed outcomes) u1) }))))

      (ok true))))

(define-public (drop-from-service (enrollment-id uint))
  (let ((enrollment (unwrap! (map-get? service-enrollments enrollment-id) ERR-NOT-FOUND)))
    (begin
      (asserts! (or (is-eq tx-sender (get resident enrollment))
                    (is-authorized tx-sender)) ERR-UNAUTHORIZED)
      (asserts! (is-eq (get status enrollment) "enrolled") ERR-INVALID-INPUT)

      (map-set service-enrollments enrollment-id
        (merge enrollment { status: "dropped" }))

      (let ((service-id (get service-id enrollment))
            (service (unwrap! (map-get? community-services service-id) ERR-SERVICE-NOT-FOUND))
            (outcomes (unwrap! (map-get? service-outcomes service-id) ERR-SERVICE-NOT-FOUND)))
        (begin
          (map-set community-services service-id
            (merge service { current-enrollment: (- (get current-enrollment service) u1) }))

          (map-set service-outcomes service-id
            (merge outcomes { dropped-out: (+ (get dropped-out outcomes) u1) }))))

      (ok true))))

(define-public (update-service-status (service-id uint) (new-status (string-ascii 20)))
  (let ((service (unwrap! (map-get? community-services service-id) ERR-SERVICE-NOT-FOUND)))
    (begin
      (asserts! (is-authorized tx-sender) ERR-UNAUTHORIZED)
      (asserts! (or (is-eq new-status "available")
                    (is-eq new-status "full")
                    (is-eq new-status "suspended")
                    (is-eq new-status "discontinued")) ERR-INVALID-INPUT)

      (map-set community-services service-id
        (merge service { status: new-status }))

      (ok true))))

;; Read-only Functions
(define-read-only (get-community-service (service-id uint))
  (map-get? community-services service-id))

(define-read-only (get-service-enrollment (enrollment-id uint))
  (map-get? service-enrollments enrollment-id))

(define-read-only (get-resident-services (resident principal))
  (default-to (list) (map-get? resident-services resident)))

(define-read-only (get-service-participants (service-id uint))
  (default-to (list) (map-get? service-participants service-id)))

(define-read-only (get-service-outcomes (service-id uint))
  (map-get? service-outcomes service-id))

(define-read-only (get-total-services)
  (var-get total-services))

(define-read-only (get-available-services)
  (var-get total-services))
