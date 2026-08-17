# Provincial Assembly of Punjab - Smart Identity & Access Card System

## Scope and assumptions

This design treats the supplied card artwork as a reference for card categories and visible information only. The following are **observed from the references**: distinct staff, retired, MPA, press, media, and Speaker's Box visitor cards; front/back layouts; photographs; card numbers; dates; signatures; instructions; and QR verification. Encryption, approvals, RBAC, audit trails, dynamic verification, and anti-cloning controls are **recommendations**, not asserted Assembly policy.

## A. Requirements analysis

### Functional requirements

- Maintain people, departments/organizations, designations, card types, and category-specific attributes.
- Issue, approve, print, activate, renew, replace, suspend, revoke, cancel, report lost, return, and retire cards.
- Generate a unique card number and a unique QR verification token for each physical card instance.
- Render a print-ready front and back from approved template data; never manually edit holder data in an artwork file.
- Let authorized users scan or enter a QR/card number and receive a current verification decision.
- Record every lifecycle action and every verification attempt.
- Apply role-based permissions and approvals before printing or activation.

### Non-functional requirements

- Privacy: do not place CNIC, date of birth, addresses, or personnel records in a QR code or public verification page.
- Security: TLS, token hashing, least privilege, MFA for privileged staff, server-side authorization, audit retention, backup/recovery, and rate limiting.
- Reliability: transactionally prevent duplicate card numbers/tokens, retain historical cards, and make status checks real-time.
- Usability: responsive administrator interface; high-contrast, plain-language public verification screen; print-safe 85.60 x 53.98 mm card templates with bleed specified by the selected printer.
- Accessibility: keyboard-operable forms, labels/error summaries, adequate contrast, non-colour status labels, and readable type at print size.

## B. Card design system

**Institutional base:** deep Punjab Assembly navy, restrained gold accent, white information surfaces, clear sans-serif body type, and a single protected institutional-mark area. Use a consistent 85.60 x 53.98 mm landscape canvas, 3 mm bleed (recommendation), safe margins, deterministic card number placement, and an accessible type scale.

**Front hierarchy:** institutional mark and name -> card category -> portrait -> holder name -> role/identifier -> issue/expiry -> card number. The front is deliberately sparse and does not contain dense conditions.

**Back hierarchy:** QR code with “Scan to verify” instruction -> current validity disclaimer -> loss/return contact -> short category-appropriate conditions -> issuing authority. QR has a quiet zone, high contrast, and a human-readable short verification reference beneath it.

**Recommended security layer:** cryptographically signed QR token, microtext or UV/guilloché security art where the card printer supports it, template/version ID, print batch ID, and optional hologram area. These features require procurement and policy approval before adoption.

## C. Card specifications

| Type | Front fields | Back fields | Validity and special rules |
|---|---|---|---|
| Serving employee | photo, name, employee ID, designation, department, issue/expiry, card number | QR, return instructions, loss contact, access disclaimer | Active while employed and within expiry; department/access changes require reissue or controlled update. |
| Retired employee | photo, name, former designation, employee ID, retirement date, card number | QR, restricted-use statement, return contact | Card status is `retired`; access permissions must be explicitly configured, never inferred from the card. |
| MPA | photo, name, MPA/constituency, membership/card number, issue/expiry, authorized signature if approved | QR, member-card conditions, issuing authority | Validity follows an approved membership/term source; do not invent term dates from design assumptions. |
| Press Gallery | photo, name, media organization, press ID, issue/expiry, card number | QR, display/return conditions, media rules | Status must be instantly suspendable/revocable; public verification shows only minimum identity. |
| Media / Press | photo, name, media house, role, press ID, issue/expiry | QR, limited-area conditions, return contact | Separate access scope from visual category; access rules live in the system, not only print. |
| Speaker's Box visitor | name, host/reference, visit date, visitor/card number; photo only if required by policy | QR, conditions, surrender-at-exit note, contact | Short-lived; auto-expire at end of approved visit unless extended. |

The QR payload is only a versioned opaque URL, e.g. `https://verify.example.gov.pk/v/eyJ...`; it must not encode raw CNIC, name, access rights, or any other personal data.

## D. QR verification architecture and workflow

1. Issuance service creates a 256-bit random secret, stores only a SHA-256/HMAC-derived lookup hash, then issues a signed/opaque verification URL.
2. Card generator converts that URL to a high-error-correction QR image and binds it to exactly one card instance and template version.
3. A verifier scans the QR. The verification gateway normalizes the token, applies IP/device rate limits, validates signature/format, and looks up the token hash.
4. The service checks token revocation/expiry, card status, issue/expiry dates, and replacement linkage in one transactionally consistent read.
5. The result is logged without retaining unnecessary full token values.
6. A public page shows `VALID`, `NOT VALID`, or `RESTRICTED` plus card type, masked holder name (where policy permits), masked card reference, expiry state, and a timestamp. CNIC, contact data, full address, detailed reason, and access permissions remain private. A signed-in Verification Officer can see additional justified fields.

Unknown, malformed, duplicated/reused, revoked, lost, suspended, cancelled, and expired tokens all produce an unambiguous “not valid for access” result, a generic public reason, and an audit/verification event. Replacing a card revokes the old physical-card token before the replacement activates.

## E. Conceptual data model

```mermaid
erDiagram
  PERSON ||--o{ CARD : holds
  CARD_TYPE ||--o{ CARD : classifies
  CARD_STATUS ||--o{ CARD : current_status
  ORGANIZATION ||--o{ PERSON : belongs_to
  DEPARTMENT ||--o{ PERSON : assigned_to
  DESIGNATION ||--o{ PERSON : has
  CARD ||--o{ QR_TOKEN : has
  CARD ||--o{ CARD_LIFECYCLE_EVENT : records
  CARD ||--o{ VERIFICATION_LOG : receives
  CARD ||--o{ CARD_PRINT_JOB : prints
  USER ||--o{ AUDIT_LOG : performs
  USER }o--o{ ROLE : assigned
```

Important keys: `person_id`, `card_id`, `card_type_id`, `status_code`, `qr_token_id`, `user_id`, and `audit_id` are primary keys. `card.card_no`, `person.cnic` (when captured), and `qr_token.token_hash` are unique. `cards.replaced_by_card_id` forms an auditable self-reference. Category-specific records use `card_id` as both PK and FK. Do not hard-delete issuance, status, token, verification, or audit history.

The executable MySQL proposal is in [`database/production-schema.sql`](../database/production-schema.sql).

## F. Production architecture

```mermaid
flowchart LR
  UI[Administrator UI] --> API[API / BFF]
  VERIFY[Public Verification UI] --> VG[Verification Gateway]
  API --> AUTH[Authentication and RBAC]
  API --> DB[(Encrypted relational database)]
  API --> QR[QR token service]
  API --> CARD[Card rendering / print service]
  VG --> DB
  CARD --> DB
  API --> AUDIT[Audit/event service]
  VG --> AUDIT
```

- **Administrator UI:** controlled issuance and lifecycle actions.
- **API/BFF:** validates input, enforces authorization, drives transactions, and returns only role-appropriate data.
- **Authentication/RBAC:** SSO/identity-provider integration if available; MFA for privileged roles; server-side permission checks.
- **Database:** normalized source of truth, encrypted backups, restricted service accounts, migrations, and retention policy.
- **QR/card services:** isolated secrets, queued print jobs, deterministic template rendering, and no raw token disclosure in logs.
- **Verification gateway:** minimal anonymous endpoint, anti-automation controls, current-status decision, and event logging.

## G. Proposed user roles

| Role | Permissions |
|---|---|
| Super Administrator | tenant/system settings, role assignment, break-glass administration; no routine issuance by default. |
| System Administrator | users, templates, integrations, reports, operational configuration. |
| Card Issuing Officer | create person/card drafts, upload approved photo, generate preview/QR, submit print request. |
| Department Officer | view and confirm people in own department; submit/approve scoped requests. |
| Verification Officer | use authenticated verification view and report suspected misuse; cannot alter issuance data. |
| Auditor | read-only lifecycle, audit, and verification records; no card changes. |

Use separation of duties: a user who creates a card should not be the only required approver for its activation.

## H. User workflows

**Issue:** create/select person -> select card type -> collect only type-required data -> duplicate checks -> upload/crop photo -> preview -> submit -> authorized approval -> generate token/print job -> quality check -> activate -> issue and log receipt.

**Renew:** request -> eligibility/approval -> create new physical card instance -> revoke old token at activation -> print/issue -> retain old card history.

**Replace/lost:** report -> immediately mark old card `lost`/`suspended` and revoke its token -> investigate/approve -> issue replacement with a new number/token -> link replacement relationship.

**Suspend/cancel/revoke/reactivate:** permitted role selects reason category and effective time -> approval where configured -> atomic card/token status update -> audit log -> verification reflects change immediately. Reactivation must be a consciously approved action, not an automatic expiry override.

## I. Security recommendations

- Use opaque, high-entropy, single-card tokens; hash them at rest and rotate/revoke on replacement.
- Serve all interfaces over TLS; use secure, HTTP-only, same-site session cookies or a well-scoped token approach.
- Mask CNIC by default in interfaces and never return it from public verification.
- Encrypt sensitive data at rest where supported; manage keys separately; restrict database/service accounts.
- Validate every lifecycle transition server-side; use database constraints and optimistic concurrency to prevent duplicate issuance.
- Log actor, timestamp, object, before/after summary, correlation ID, and reason; protect logs from alteration.
- Rate-limit verification, alert on anomalies, and avoid revealing whether a guessed card number exists beyond a generic invalid result.
- Complete privacy, retention, legal, printer-security, and penetration-test reviews before production.

## J. UI/UX recommendations

The dashboard should show workload and risk: draft/awaiting approval/active/expiring/suspended/lost cards, print-job status, and recent verification alerts. Registry tables need column selection, filtering by status/type/department/date, masked sensitive values, and lifecycle history. Issuance is a guided stepper with contextual fields per card type, inline validation, duplicate detection, photo crop, card preview, and explicit review/approval state.

The public verification UI is mobile-first: one scan result, large status text/icon, clear next action, minimal data, no exposed administration paths, and a timestamp. It should never claim physical access entitlement solely because a visual card appears authentic; verification is only a current credential-status decision.

## K. Implementation roadmap

1. **Requirements & analysis:** confirm fields, ownership, retention, card policies, type rules, and printer constraints.
2. **Database & backend:** approve migrations, RBAC, lifecycle state machine, audit service, and secure API contract.
3. **Card design & generation:** approve templates, print proofs, image handling, and template/version controls.
4. **QR verification:** implement opaque-token service, public verification response, logs, rate limits, and test invalid states.
5. **Admin dashboard:** implement scoped workflows, approvals, registry, print queue, reports, and accessibility review.
6. **Security testing:** threat model, code review, permission tests, token tests, dependency scan, penetration test, and recovery exercise.
7. **User acceptance testing:** scripted acceptance for every type/status/lifecycle action and representative print batches.
8. **Deployment & maintenance:** controlled rollout, monitoring, backups, incident process, staff training, template change control, and periodic access review.
