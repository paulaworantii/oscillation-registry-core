;; oscillation-registry-core
;; 
;; Decentralized infrastructure enabling secure audio asset custody and distribution
;; Facilitates rights management, access control, and collaborative curation
;; Engineered with Clarity for maximum transparency and immutable operations

;; Primary system counters for tracking registered entities
(define-data-var total-tracked-frequencies uint u0)
(define-data-var total-harmonic-clusters uint u0)

;; Administrative access control and operational error codes
(define-constant VAULT-OVERSEER tx-sender)
(define-constant ERR-DURATION-BOUNDS (err u301))
(define-constant ERR-INSUFFICIENT-AUTHORIZATION (err u302)) 
(define-constant ERR-ACCESS-DENIED (err u303))
(define-constant ERR-ADMINISTRATIVE-PRIVILEGES-REQUIRED (err u304))
(define-constant ERR-PROHIBITED-OPERATION (err u305))
(define-constant ERR-FREQUENCY-NOT-FOUND (err u306))
(define-constant ERR-FREQUENCY-ALREADY-EXISTS (err u307))
(define-constant ERR-INVALID-IDENTIFIER (err u308))

;; Core frequency asset registry with comprehensive metadata storage
(define-map frequency-vault-registry
    {frequency-key: uint}
    {
        audio-designation: (string-ascii 64),
        original-creator: (string-ascii 32),
        custody-principal: principal,
        duration-in-seconds: uint,
        genesis-block: uint,
        classification-type: (string-ascii 32),
        metadata-tags: (list 8 (string-ascii 24))
    }
)

;; Listener authorization matrix for controlled access distribution
(define-map listener-authorization-matrix
    {frequency-reference: uint, authorized-principal: principal}
    {authorization-status: bool}
)

;; Individual curator collection management system
(define-map curator-workspace-registry
    {workspace-owner: principal, workspace-identifier: uint}
    {
        workspace-title: (string-ascii 64),
        workspace-description: (string-ascii 128),
        workspace-genesis-block: uint,
        workspace-last-modified-block: uint,
        total-workspace-frequencies: uint,
        public-visibility-flag: bool
    }
)

;; Workspace frequency membership tracking
(define-map workspace-frequency-associations
    {workspace-owner: principal, workspace-identifier: uint, frequency-reference: uint}
    {
        association-genesis-block: uint,
        workspace-position-index: uint
    }
)

;; Curator workspace counter management
(define-map curator-workspace-counters
    {workspace-curator: principal}
    {most-recent-workspace-id: uint}
)

;; Harmonic cluster registry for collaborative frequency groups
(define-map harmonic-cluster-registry
    {cluster-identifier: uint}
    {
        cluster-designation: (string-ascii 64),
        cluster-narrative: (string-ascii 256),
        cluster-architect: principal,
        cluster-aesthetic: (string-ascii 32),
        cluster-genesis-block: uint,
        cluster-modification-block: uint,
        cluster-frequency-count: uint,
        collaboration-enabled: bool
    }
)

;; Cluster participant management system
(define-map cluster-participant-registry
    {cluster-reference: uint, participant-principal: principal}
    {
        participation-active: bool,
        participation-genesis-block: uint,
        architect-privileges: bool
    }
)

;; Cluster frequency associations tracking
(define-map cluster-frequency-registry
    {cluster-reference: uint, frequency-reference: uint}
    {
        contributing-participant: principal,
        integration-block: uint
    }
)

;; Authorization history ledger for audit trails
(define-map authorization-history-ledger
    {frequency-reference: uint, grantor-principal: principal, grantee-principal: principal}
    {
        authorization-genesis-block: uint,
        authorization-termination-block: uint,
        authorization-currently-active: bool
    }
)

;; Community evaluation and feedback system
(define-map community-evaluation-registry
    {frequency-reference: uint, evaluator-principal: principal}
    {
        evaluation-score: uint,
        evaluation-narrative: (optional (string-ascii 256)),
        evaluation-last-updated-block: uint,
        evaluation-initial-block: uint
    }
)

;; Aggregated evaluation metrics tracking
(define-map evaluation-metrics-registry
    {frequency-reference: uint}
    {
        total-evaluation-count: uint,
        most-recent-evaluation-block: uint
    }
)

;; Validation utilities for system integrity

;; Confirms existence of frequency in vault registry
(define-private (verify-frequency-existence (frequency-ref uint))
    (is-some (map-get? frequency-vault-registry {frequency-key: frequency-ref}))
)

;; Validates custody rights for frequency operations
(define-private (validate-custody-rights (frequency-ref uint) (requesting-principal principal))
    (match (map-get? frequency-vault-registry {frequency-key: frequency-ref})
        frequency-record (is-eq (get custody-principal frequency-record) requesting-principal)
        false
    )
)

;; Retrieves frequency duration for validation purposes
(define-private (extract-frequency-duration (frequency-ref uint))
    (default-to u0 
        (get duration-in-seconds 
            (map-get? frequency-vault-registry {frequency-key: frequency-ref})
        )
    )
)

;; Validates individual metadata tag format compliance
(define-private (validate-metadata-tag (tag-element (string-ascii 24)))
    (and 
        (> (len tag-element) u0)
        (< (len tag-element) u25)
    )
)

;; Validates complete metadata tag collection
(define-private (validate-metadata-collection (tag-collection (list 8 (string-ascii 24))))
    (and
        (> (len tag-collection) u0)
        (<= (len tag-collection) u8)
        (is-eq (len (filter validate-metadata-tag tag-collection)) (len tag-collection))
    )
)

;; Retrieves most recent workspace identifier for curator
(define-private (extract-latest-workspace-id (curator-principal principal))
    (get most-recent-workspace-id (default-to {most-recent-workspace-id: u0} 
        (map-get? curator-workspace-counters {workspace-curator: curator-principal})))
)

;; Prepares frequency data for batch processing operations
(define-private (prepare-frequency-reference (frequency-ref uint))
    {frequency-reference: frequency-ref}
)

;; Integrates frequency into cluster during bulk operations
(define-private (execute-cluster-frequency-integration (frequency-data {frequency-reference: uint}))
    (let
        ((target-frequency-ref (get frequency-reference frequency-data)))
        (and 
            (verify-frequency-existence target-frequency-ref)
            (map-insert cluster-frequency-registry
                {cluster-reference: (var-get total-harmonic-clusters), frequency-reference: target-frequency-ref}
                {
                    contributing-participant: tx-sender,
                    integration-block: block-height
                }
            )
        )
    )
)

;; Primary frequency registration operation
(define-public (register-frequency-asset 
        (audio-designation (string-ascii 64))
        (original-creator (string-ascii 32))
        (duration-in-seconds uint)
        (classification-type (string-ascii 32))
        (metadata-tags (list 8 (string-ascii 24)))
    )
    (let
        ((next-frequency-identifier (+ (var-get total-tracked-frequencies) u1)))

        ;; Comprehensive input validation
        (asserts! (and (> (len audio-designation) u0) (< (len audio-designation) u65)) ERR-INVALID-IDENTIFIER)
        (asserts! (and (> (len original-creator) u0) (< (len original-creator) u33)) ERR-INVALID-IDENTIFIER)
        (asserts! (and (> duration-in-seconds u0) (< duration-in-seconds u10000)) ERR-DURATION-BOUNDS)
        (asserts! (and (> (len classification-type) u0) (< (len classification-type) u33)) ERR-INVALID-IDENTIFIER)
        (asserts! (validate-metadata-collection metadata-tags) ERR-INVALID-IDENTIFIER)

        ;; Register frequency in primary vault
        (map-insert frequency-vault-registry
            {frequency-key: next-frequency-identifier}
            {
                audio-designation: audio-designation,
                original-creator: original-creator,
                custody-principal: tx-sender,
                duration-in-seconds: duration-in-seconds,
                genesis-block: block-height,
                classification-type: classification-type,
                metadata-tags: metadata-tags
            }
        )

        ;; Initialize self-authorization for frequency owner
        (map-insert listener-authorization-matrix
            {frequency-reference: next-frequency-identifier, authorized-principal: tx-sender}
            {authorization-status: true}
        )

        ;; Update global frequency counter
        (var-set total-tracked-frequencies next-frequency-identifier)
        (ok next-frequency-identifier)
    )
)

;; Frequency asset removal from vault registry
(define-public (remove-frequency-asset (frequency-ref uint))
    (let
        ((frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND)))

        ;; Authorization and existence validation
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (is-eq (get custody-principal frequency-record) tx-sender) ERR-INSUFFICIENT-AUTHORIZATION)

        ;; Execute frequency removal operations
        (map-delete frequency-vault-registry {frequency-key: frequency-ref})
        (map-delete listener-authorization-matrix {frequency-reference: frequency-ref, authorized-principal: tx-sender})
        (ok true)
    )
)

;; Custody transfer operation for frequency assets
(define-public (transfer-frequency-custody (frequency-ref uint) (new-custody-principal principal))
    (let
        ((frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND)))

        ;; Authorization and existence validation
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (is-eq (get custody-principal frequency-record) tx-sender) ERR-INSUFFICIENT-AUTHORIZATION)

        ;; Execute custody transfer
        (map-set frequency-vault-registry
            {frequency-key: frequency-ref}
            (merge frequency-record {custody-principal: new-custody-principal})
        )
        (ok true)
    )
)

;; Comprehensive frequency metadata modification
(define-public (modify-frequency-metadata 
        (frequency-ref uint) 
        (updated-designation (string-ascii 64)) 
        (updated-duration uint) 
        (updated-classification (string-ascii 32)) 
        (updated-metadata-tags (list 8 (string-ascii 24)))
    )
    (let
        ((frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND)))

        ;; Authorization and existence validation
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (is-eq (get custody-principal frequency-record) tx-sender) ERR-INSUFFICIENT-AUTHORIZATION)
        (asserts! (and (> (len updated-designation) u0) (< (len updated-designation) u65)) ERR-INVALID-IDENTIFIER)
        (asserts! (and (> updated-duration u0) (< updated-duration u10000)) ERR-DURATION-BOUNDS)
        (asserts! (and (> (len updated-classification) u0) (< (len updated-classification) u33)) ERR-INVALID-IDENTIFIER)
        (asserts! (validate-metadata-collection updated-metadata-tags) ERR-INVALID-IDENTIFIER)

        ;; Apply metadata modifications
        (map-set frequency-vault-registry
            {frequency-key: frequency-ref}
            (merge frequency-record {
                audio-designation: updated-designation,
                duration-in-seconds: updated-duration,
                classification-type: updated-classification,
                metadata-tags: updated-metadata-tags
            })
        )
        (ok true)
    )
)

;; Workspace frequency integration operation
(define-public (integrate-frequency-to-workspace 
        (workspace-identifier uint)
        (frequency-ref uint)
    )
    (let
        ((workspace-record (unwrap! (map-get? curator-workspace-registry {workspace-owner: tx-sender, workspace-identifier: workspace-identifier}) ERR-FREQUENCY-NOT-FOUND))
         (frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND))
         (current-authorization (default-to {authorization-status: false} (map-get? listener-authorization-matrix {frequency-reference: frequency-ref, authorized-principal: tx-sender}))))

        ;; Comprehensive validation checks
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (or 
                    (is-eq (get custody-principal frequency-record) tx-sender)
                    (get authorization-status current-authorization)
                  ) 
                ERR-ACCESS-DENIED)

        ;; Prevent duplicate frequency associations
        (asserts! (is-none (map-get? workspace-frequency-associations {workspace-owner: tx-sender, workspace-identifier: workspace-identifier, frequency-reference: frequency-ref})) 
                 ERR-FREQUENCY-ALREADY-EXISTS)

        (ok true)
    )
)

;; Authorization distribution for frequency access
(define-public (distribute-frequency-authorization 
        (frequency-ref uint)
        (target-principal principal)
    )
    (let
        ((frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND)))

        ;; Authorization and existence validation
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (is-eq (get custody-principal frequency-record) tx-sender) ERR-INSUFFICIENT-AUTHORIZATION)
        (asserts! (not (is-eq tx-sender target-principal)) ERR-INVALID-IDENTIFIER)

        ;; Prevent duplicate authorization grants
        (asserts! (is-none (map-get? listener-authorization-matrix {frequency-reference: frequency-ref, authorized-principal: target-principal})) 
                 ERR-FREQUENCY-ALREADY-EXISTS)

        ;; Execute authorization grant
        (map-insert listener-authorization-matrix
            {frequency-reference: frequency-ref, authorized-principal: target-principal}
            {authorization-status: true}
        )

        ;; Document authorization in history ledger
        (map-insert authorization-history-ledger
            {frequency-reference: frequency-ref, grantor-principal: tx-sender, grantee-principal: target-principal}
            {
                authorization-genesis-block: block-height,
                authorization-termination-block: u0,
                authorization-currently-active: true
            }
        )

        (ok true)
    )
)

;; Authorization termination for frequency access
(define-public (terminate-frequency-authorization 
        (frequency-ref uint)
        (target-principal principal)
    )
    (let
        ((frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND))
         (authorization-record (unwrap! (map-get? authorization-history-ledger {frequency-reference: frequency-ref, grantor-principal: tx-sender, grantee-principal: target-principal}) ERR-FREQUENCY-NOT-FOUND)))

        ;; Authorization and existence validation
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (is-eq (get custody-principal frequency-record) tx-sender) ERR-INSUFFICIENT-AUTHORIZATION)
        (asserts! (get authorization-currently-active authorization-record) ERR-ACCESS-DENIED)

        (ok true)
    )
)

;; Community feedback submission for frequency evaluation
(define-public (submit-frequency-evaluation 
        (frequency-ref uint)
        (evaluation-score uint)
        (evaluation-narrative (optional (string-ascii 256)))
    )
    (let
        ((frequency-record (unwrap! (map-get? frequency-vault-registry {frequency-key: frequency-ref}) ERR-FREQUENCY-NOT-FOUND))
         (current-authorization (default-to {authorization-status: false} (map-get? listener-authorization-matrix {frequency-reference: frequency-ref, authorized-principal: tx-sender})))
         (previous-evaluation (map-get? community-evaluation-registry {frequency-reference: frequency-ref, evaluator-principal: tx-sender})))

        ;; Authorization and existence validation
        (asserts! (verify-frequency-existence frequency-ref) ERR-FREQUENCY-NOT-FOUND)
        (asserts! (or 
                    (is-eq (get custody-principal frequency-record) tx-sender)
                    (get authorization-status current-authorization)
                  ) 
                ERR-ACCESS-DENIED)
        (asserts! (and (>= evaluation-score u1) (<= evaluation-score u5)) ERR-INVALID-IDENTIFIER)

        ;; Validate narrative length constraints if provided
        (if (is-some evaluation-narrative)
            (asserts! (and 
                        (> (len (default-to "" evaluation-narrative)) u0) 
                        (< (len (default-to "" evaluation-narrative)) u257)
                      ) 
                    ERR-INVALID-IDENTIFIER)
            true
        )

        ;; Process evaluation submission or update
        (if (is-some previous-evaluation)
            ;; Update existing evaluation record
            (map-set community-evaluation-registry
                {frequency-reference: frequency-ref, evaluator-principal: tx-sender}
                {
                    evaluation-score: evaluation-score,
                    evaluation-narrative: evaluation-narrative,
                    evaluation-last-updated-block: block-height,
                    evaluation-initial-block: (get evaluation-initial-block (unwrap! previous-evaluation ERR-FREQUENCY-NOT-FOUND))
                }
            )
            ;; Create new evaluation record
            (map-insert community-evaluation-registry
                {frequency-reference: frequency-ref, evaluator-principal: tx-sender}
                {
                    evaluation-score: evaluation-score,
                    evaluation-narrative: evaluation-narrative,
                    evaluation-last-updated-block: block-height,
                    evaluation-initial-block: block-height
                }
            )
        )

        ;; Update aggregated evaluation metrics
        (match (map-get? evaluation-metrics-registry {frequency-reference: frequency-ref})
            existing-metrics (map-set evaluation-metrics-registry
                {frequency-reference: frequency-ref}
                (merge existing-metrics {
                    total-evaluation-count: (if (is-some previous-evaluation) 
                                          (get total-evaluation-count existing-metrics) 
                                          (+ (get total-evaluation-count existing-metrics) u1)),
                    most-recent-evaluation-block: block-height
                })
            )
            (map-insert evaluation-metrics-registry
                {frequency-reference: frequency-ref}
                {
                    total-evaluation-count: u1,
                    most-recent-evaluation-block: block-height
                }
            )
        )

        (ok true)
    )
)

;; Collaborative harmonic cluster creation with bulk frequency integration
(define-public (construct-harmonic-cluster
        (cluster-designation (string-ascii 64))
        (cluster-narrative (string-ascii 256))
        (cluster-aesthetic (string-ascii 32))
        (seed-frequencies (list 20 uint))
        (collaboration-enabled bool)
    )
    (let
        ((next-cluster-identifier (+ (var-get total-harmonic-clusters) u1))
         (validated-frequencies (filter verify-frequency-existence seed-frequencies)))

        ;; Input parameter validation
        (asserts! (and (> (len cluster-designation) u0) (< (len cluster-designation) u65)) ERR-INVALID-IDENTIFIER)
        (asserts! (and (> (len cluster-narrative) u0) (< (len cluster-narrative) u257)) ERR-INVALID-IDENTIFIER)
        (asserts! (and (> (len cluster-aesthetic) u0) (< (len cluster-aesthetic) u33)) ERR-INVALID-IDENTIFIER)

        ;; Establish cluster architect participation
        (map-insert cluster-participant-registry
            {cluster-reference: next-cluster-identifier, participant-principal: tx-sender}
            {
                participation-active: true,
                participation-genesis-block: block-height,
                architect-privileges: true
            }
        )

        ;; Execute bulk frequency integration
        (map execute-cluster-frequency-integration (map prepare-frequency-reference validated-frequencies))

        ;; Update global cluster counter
        (var-set total-harmonic-clusters next-cluster-identifier)

        (ok next-cluster-identifier)
    )
)

