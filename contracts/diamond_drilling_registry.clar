;; title: diamond_drilling_registry
;; version: 1.0.0
;; summary: Smart contract for Diamond Drilling Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

;; Data structures
(define-map drilling-sites
  { site-id: uint }
  {
    operator: principal,
    location: (string-ascii 100),
    depth-meters: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint
  }
)

(define-map drill-records
  { record-id: uint, site-id: uint }
  {
    drill-date: uint,
    depth-reached: uint,
    diamonds-found: uint,
    quality-grade: (string-ascii 10),
    operator: principal
  }
)

(define-map site-ownership
  { site-id: uint }
  { owner: principal }
)

;; State variables
(define-data-var next-site-id uint u1)
(define-data-var next-record-id uint u1)

;; Register new drilling site
(define-public (register-site (location (string-ascii 100)) (depth-meters uint))
  (let ((site-id (var-get next-site-id)))
    (if (> depth-meters u0)
      (begin
        (map-set drilling-sites
          { site-id: site-id }
          {
            operator: tx-sender,
            location: location,
            depth-meters: depth-meters,
            status: "active",
            created-at: burn-block-height,
            updated-at: burn-block-height
          }
        )
        (map-set site-ownership
          { site-id: site-id }
          { owner: tx-sender }
        )
        (var-set next-site-id (+ site-id u1))
        (ok site-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

;; Record drilling activity
(define-public (record-drill-activity (site-id uint) (depth-reached uint) (diamonds-found uint) (quality-grade (string-ascii 10)))
  (let (
    (site (map-get? drilling-sites { site-id: site-id }))
    (record-id (var-get next-record-id))
  )
    (match site
      site-data
        (if (is-eq (get operator site-data) tx-sender)
          (begin
            (map-set drill-records
              { record-id: record-id, site-id: site-id }
              {
                drill-date: burn-block-height,
                depth-reached: depth-reached,
                diamonds-found: diamonds-found,
                quality-grade: quality-grade,
                operator: tx-sender
              }
            )
            (var-set next-record-id (+ record-id u1))
            (ok record-id)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Update site status
(define-public (update-site-status (site-id uint) (new-status (string-ascii 20)))
  (let ((site (map-get? drilling-sites { site-id: site-id })))
    (match site
      site-data
        (if (is-eq (get operator site-data) tx-sender)
          (begin
            (map-set drilling-sites
              { site-id: site-id }
              (merge site-data { status: new-status, updated-at: burn-block-height })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Query drilling site details
(define-read-only (get-site-details (site-id uint))
  (map-get? drilling-sites { site-id: site-id })
)

;; Query total diamonds found at a site
(define-read-only (get-site-diamonds (site-id uint))
  (let ((total-records u0))
    (ok total-records)
  )
)

;; Query drill record
(define-read-only (get-drill-record (record-id uint) (site-id uint))
  (map-get? drill-records { record-id: record-id, site-id: site-id })
)

;; Get next available site ID
(define-read-only (get-next-site-id)
  (ok (var-get next-site-id))
)
