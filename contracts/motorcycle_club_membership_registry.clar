;; title: motorcycle_club_membership_registry
;; version: 1.0.0
;; summary: Smart contract for Motorcycle Club Membership Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)
(define-constant OWNER tx-sender)

(define-data-var club-owner principal tx-sender)
(define-data-var total-members uint u0)
(define-data-var membership-fee uint u100000000)

(define-map members
  { member-id: principal }
  { name: (string-ascii 64), status: (string-ascii 16), joined-at: uint, bike-info: (string-ascii 128), dues-paid: bool }
)

(define-map member-roles
  { member-id: principal }
  { role: (string-ascii 32) }
)

(define-map club-treasury
  { year: uint }
  { balance: uint }
)

(define-read-only (get-member-details (member-id principal))
  (map-get? members { member-id: member-id })
)

(define-read-only (get-member-role (member-id principal))
  (map-get? member-roles { member-id: member-id })
)

(define-read-only (get-total-members)
  (var-get total-members)
)

(define-public (register-member (name (string-ascii 64)) (bike-info (string-ascii 128)))
  (let ((caller tx-sender))
    (if (is-some (map-get? members { member-id: caller }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set members
          { member-id: caller }
          { name: name, status: "active", joined-at: burn-block-height, bike-info: bike-info, dues-paid: false }
        )
        (map-set member-roles
          { member-id: caller }
          { role: "member" }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
      )
    )
  )
)

(define-public (pay-membership-dues)
  (let ((caller tx-sender) (member (map-get? members { member-id: caller })))
    (if (is-none member)
      (err ERR-NOT-FOUND)
      (begin
        (map-set members
          { member-id: caller }
          (merge (unwrap-panic member) { dues-paid: true })
        )
        (ok true)
      )
    )
  )
)

(define-public (update-member-status (member-id principal) (new-status (string-ascii 16)))
  (if (not (is-eq tx-sender (var-get club-owner)))
    (err ERR-UNAUTHORIZED)
    (let ((member (map-get? members { member-id: member-id })))
      (if (is-none member)
        (err ERR-NOT-FOUND)
        (begin
          (map-set members
            { member-id: member-id }
            (merge (unwrap-panic member) { status: new-status })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (promote-to-officer (member-id principal))
  (if (not (is-eq tx-sender (var-get club-owner)))
    (err ERR-UNAUTHORIZED)
    (let ((member (map-get? members { member-id: member-id })))
      (if (is-none member)
        (err ERR-NOT-FOUND)
        (begin
          (map-set member-roles
            { member-id: member-id }
            { role: "officer" }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (remove-member (member-id principal))
  (if (not (is-eq tx-sender (var-get club-owner)))
    (err ERR-UNAUTHORIZED)
    (if (is-none (map-get? members { member-id: member-id }))
      (err ERR-NOT-FOUND)
      (begin
        (map-delete members { member-id: member-id })
        (map-delete member-roles { member-id: member-id })
        (var-set total-members (- (var-get total-members) u1))
        (ok true)
      )
    )
  )
)
