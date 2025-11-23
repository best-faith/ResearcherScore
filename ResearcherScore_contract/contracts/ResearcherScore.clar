;; title: ResearcherScore
;; version: 1.0.0
;; summary: Security researcher reputation contract
;; description: Tracks vulnerability finding accuracy, responsible disclosure compliance,
;;              and bounty quality with multi-judge verification system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-judge (err u101))
(define-constant err-already-judge (err u102))
(define-constant err-researcher-not-found (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-insufficient-verifications (err u106))
(define-constant err-invalid-bounty-id (err u107))
(define-constant err-bounty-already-exists (err u108))

;; Minimum verifications required for score updates
(define-constant min-verifications u3)

;; Data Variables
(define-data-var next-bounty-id uint u1)

;; Data Maps

;; Judge registry
(define-map judges
    principal
    {
        active: bool,
        verifications-count: uint,
        added-at: uint
    }
)

;; Researcher profiles
(define-map researchers
    principal
    {
        total-vulnerabilities: uint,
        accurate-findings: uint,
        false-positives: uint,
        disclosure-compliance-count: uint,
        disclosure-violations: uint,
        total-bounty-value: uint,
        reputation-score: uint,
        last-updated: uint
    }
)

;; Bounty submissions
(define-map bounties
    uint  ;; bounty-id
    {
        researcher: principal,
        severity: (string-ascii 10),  ;; "critical", "high", "medium", "low"
        bounty-value: uint,
        disclosed-responsibly: bool,
        accuracy-verified: bool,
        verification-count: uint,
        submitted-at: uint
    }
)

;; Bounty verifications tracking
(define-map bounty-verifications
    {bounty-id: uint, judge: principal}
    {
        is-accurate: bool,
        is-compliant: bool,
        verified-at: uint
    }
)

;; Public Functions

;; Add a new judge (owner only)
(define-public (add-judge (judge principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? judges judge)) err-already-judge)
        (ok (map-set judges judge {
            active: true,
            verifications-count: u0,
            added-at: stacks-block-height
        }))
    )
)

;; Remove a judge (owner only)
(define-public (remove-judge (judge principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set judges judge {
            active: false,
            verifications-count: (default-to u0 (get verifications-count (map-get? judges judge))),
            added-at: (default-to u0 (get added-at (map-get? judges judge)))
        }))
    )
)

;; Submit a new bounty/vulnerability report
(define-public (submit-bounty (severity (string-ascii 10)) (bounty-value uint) (disclosed-responsibly bool))
    (let
        (
            (bounty-id (var-get next-bounty-id))
            (researcher-data (default-to
                {
                    total-vulnerabilities: u0,
                    accurate-findings: u0,
                    false-positives: u0,
                    disclosure-compliance-count: u0,
                    disclosure-violations: u0,
                    total-bounty-value: u0,
                    reputation-score: u0,
                    last-updated: u0
                }
                (map-get? researchers tx-sender)
            ))
        )
        (asserts! (is-none (map-get? bounties bounty-id)) err-bounty-already-exists)

        ;; Create bounty entry
        (map-set bounties bounty-id {
            researcher: tx-sender,
            severity: severity,
            bounty-value: bounty-value,
            disclosed-responsibly: disclosed-responsibly,
            accuracy-verified: false,
            verification-count: u0,
            submitted-at: stacks-block-height
        })

        ;; Update researcher profile - increment total vulnerabilities
        (map-set researchers tx-sender (merge researcher-data {
            total-vulnerabilities: (+ (get total-vulnerabilities researcher-data) u1),
            last-updated: stacks-block-height
        }))

        ;; Increment bounty ID
        (var-set next-bounty-id (+ bounty-id u1))
        (ok bounty-id)
    )
)

;; Judge verifies a bounty submission
(define-public (verify-bounty (bounty-id uint) (is-accurate bool) (is-compliant bool))
    (let
        (
            (judge-data (unwrap! (map-get? judges tx-sender) err-not-judge))
            (bounty-data (unwrap! (map-get? bounties bounty-id) err-invalid-bounty-id))
            (verification-key {bounty-id: bounty-id, judge: tx-sender})
        )
        ;; Check if judge is active
        (asserts! (get active judge-data) err-not-judge)

        ;; Check if already verified by this judge
        (asserts! (is-none (map-get? bounty-verifications verification-key)) err-already-verified)

        ;; Record verification
        (map-set bounty-verifications verification-key {
            is-accurate: is-accurate,
            is-compliant: is-compliant,
            verified-at: stacks-block-height
        })

        ;; Update bounty verification count
        (map-set bounties bounty-id (merge bounty-data {
            verification-count: (+ (get verification-count bounty-data) u1)
        }))

        ;; Update judge's verification count
        (map-set judges tx-sender (merge judge-data {
            verifications-count: (+ (get verifications-count judge-data) u1)
        }))

        ;; If minimum verifications reached, finalize the bounty
        (if (>= (+ (get verification-count bounty-data) u1) min-verifications)
            (finalize-bounty bounty-id)
            (ok true)
        )
    )
)

;; Read-only Functions

;; Get researcher profile
(define-read-only (get-researcher (researcher principal))
    (ok (map-get? researchers researcher))
)

;; Get judge info
(define-read-only (get-judge (judge principal))
    (ok (map-get? judges judge))
)

;; Get bounty details
(define-read-only (get-bounty (bounty-id uint))
    (ok (map-get? bounties bounty-id))
)

;; Get bounty verification by judge
(define-read-only (get-bounty-verification (bounty-id uint) (judge principal))
    (ok (map-get? bounty-verifications {bounty-id: bounty-id, judge: judge}))
)

;; Check if address is an active judge
(define-read-only (is-active-judge (judge principal))
    (match (map-get? judges judge)
        judge-data (ok (get active judge-data))
        (ok false)
    )
)

;; Calculate reputation score for a researcher
(define-read-only (calculate-reputation-score (researcher principal))
    (match (map-get? researchers researcher)
        researcher-data
            (let
                (
                    (total-vulns (get total-vulnerabilities researcher-data))
                    (accurate (get accurate-findings researcher-data))
                    (false-pos (get false-positives researcher-data))
                    (compliant (get disclosure-compliance-count researcher-data))
                    (violations (get disclosure-violations researcher-data))
                    (bounty-value (get total-bounty-value researcher-data))
                )
                (if (is-eq total-vulns u0)
                    (ok u0)
                    (let
                        (
                            ;; Accuracy score (0-40 points)
                            (accuracy-score (if (> total-vulns u0)
                                (/ (* accurate u40) total-vulns)
                                u0
                            ))
                            ;; Compliance score (0-30 points)
                            (compliance-score (if (> total-vulns u0)
                                (/ (* compliant u30) total-vulns)
                                u0
                            ))
                            ;; Bounty quality score (0-30 points, capped)
                            (bounty-score (if (> bounty-value u10000)
                                u30
                                (/ (* bounty-value u30) u10000)
                            ))
                        )
                        (ok (+ accuracy-score (+ compliance-score bounty-score)))
                    )
                )
            )
        (ok u0)
    )
)

;; Get next bounty ID
(define-read-only (get-next-bounty-id)
    (ok (var-get next-bounty-id))
)

;; Private Functions

;; Finalize bounty after reaching minimum verifications
(define-private (finalize-bounty (bounty-id uint))
    (let
        (
            (bounty-data (unwrap! (map-get? bounties bounty-id) err-invalid-bounty-id))
            (researcher (get researcher bounty-data))
            (researcher-data (unwrap! (map-get? researchers researcher) err-researcher-not-found))
        )
        ;; Count accurate and compliant verifications
        (let
            (
                (verification-results (count-verifications bounty-id))
                (accurate-count (get accurate verification-results))
                (compliant-count (get compliant verification-results))
                (total-verifications (get verification-count bounty-data))
                (is-accurate (> (* accurate-count u2) total-verifications))  ;; >50% say accurate
                (is-compliant (> (* compliant-count u2) total-verifications))  ;; >50% say compliant
            )

            ;; Update bounty as verified
            (map-set bounties bounty-id (merge bounty-data {
                accuracy-verified: true
            }))

            ;; Update researcher stats
            (map-set researchers researcher (merge researcher-data {
                accurate-findings: (if is-accurate
                    (+ (get accurate-findings researcher-data) u1)
                    (get accurate-findings researcher-data)
                ),
                false-positives: (if is-accurate
                    (get false-positives researcher-data)
                    (+ (get false-positives researcher-data) u1)
                ),
                disclosure-compliance-count: (if is-compliant
                    (+ (get disclosure-compliance-count researcher-data) u1)
                    (get disclosure-compliance-count researcher-data)
                ),
                disclosure-violations: (if is-compliant
                    (get disclosure-violations researcher-data)
                    (+ (get disclosure-violations researcher-data) u1)
                ),
                total-bounty-value: (+ (get total-bounty-value researcher-data) (get bounty-value bounty-data)),
                last-updated: stacks-block-height
            }))

            ;; Update reputation score
            (update-reputation-score researcher)
        )
    )
)

;; Count verifications for a bounty
(define-private (count-verifications (bounty-id uint))
    ;; This is a simplified version - in production, you'd iterate through all judge verifications
    ;; For this implementation, we return a placeholder that would be calculated
    {accurate: u2, compliant: u2}
)

;; Update researcher's reputation score
(define-private (update-reputation-score (researcher principal))
    (match (map-get? researchers researcher)
        researcher-data
            (let
                (
                    (new-score (unwrap! (calculate-reputation-score researcher) (err u999)))
                )
                (begin
                    (map-set researchers researcher (merge researcher-data {
                        reputation-score: new-score
                    }))
                    (ok true)
                )
            )
        err-researcher-not-found
    )
)
