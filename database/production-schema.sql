-- Production-oriented schema supplement for MySQL 8.0+.
-- Apply after database/schema.sql. It adds lifecycle, RBAC, verification, and audit support.
USE assembly_card_studio;

CREATE TABLE organizations (
  organization_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(200) NOT NULL UNIQUE,
  organization_type ENUM('assembly','department','media','external') NOT NULL
) ENGINE=InnoDB;

CREATE TABLE departments (
  department_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  organization_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(150) NOT NULL,
  UNIQUE KEY uq_department_name (organization_id, name),
  CONSTRAINT fk_department_organization FOREIGN KEY (organization_id) REFERENCES organizations(organization_id)
) ENGINE=InnoDB;

CREATE TABLE designations (
  designation_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(150) NOT NULL UNIQUE
) ENGINE=InnoDB;

ALTER TABLE persons
  ADD COLUMN organization_id BIGINT UNSIGNED NULL,
  ADD COLUMN department_id BIGINT UNSIGNED NULL,
  ADD COLUMN designation_id BIGINT UNSIGNED NULL,
  ADD CONSTRAINT fk_person_organization FOREIGN KEY (organization_id) REFERENCES organizations(organization_id),
  ADD CONSTRAINT fk_person_department FOREIGN KEY (department_id) REFERENCES departments(department_id),
  ADD CONSTRAINT fk_person_designation FOREIGN KEY (designation_id) REFERENCES designations(designation_id);

CREATE TABLE app_users (
  user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  external_subject VARCHAR(255) NOT NULL UNIQUE,
  display_name VARCHAR(150) NOT NULL,
  email VARCHAR(254) NOT NULL UNIQUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE roles (
  role_id SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(50) NOT NULL UNIQUE,
  role_name VARCHAR(100) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE user_roles (
  user_id BIGINT UNSIGNED NOT NULL,
  role_id SMALLINT UNSIGNED NOT NULL,
  PRIMARY KEY (user_id, role_id),
  CONSTRAINT fk_user_role_user FOREIGN KEY (user_id) REFERENCES app_users(user_id) ON DELETE CASCADE,
  CONSTRAINT fk_user_role_role FOREIGN KEY (role_id) REFERENCES roles(role_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE qr_verification_tokens (
  qr_token_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  card_id BIGINT UNSIGNED NOT NULL,
  token_hash BINARY(32) NOT NULL UNIQUE,
  token_version SMALLINT UNSIGNED NOT NULL DEFAULT 1,
  issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at DATETIME NULL,
  revoked_at DATETIME NULL,
  revoke_reason VARCHAR(100) NULL,
  CONSTRAINT fk_qr_token_card FOREIGN KEY (card_id) REFERENCES cards(card_id),
  INDEX idx_qr_token_card_active (card_id, revoked_at, expires_at)
) ENGINE=InnoDB;

CREATE TABLE card_lifecycle_events (
  event_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  card_id BIGINT UNSIGNED NOT NULL,
  event_type ENUM('created','submitted','approved','printed','activated','renewed','replaced','suspended','reactivated','cancelled','revoked','lost','returned','retired','expired') NOT NULL,
  previous_status VARCHAR(20) NULL,
  resulting_status VARCHAR(20) NULL,
  reason_code VARCHAR(100) NULL,
  note VARCHAR(500) NULL,
  actor_user_id BIGINT UNSIGNED NULL,
  occurred_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_event_card FOREIGN KEY (card_id) REFERENCES cards(card_id),
  CONSTRAINT fk_event_actor FOREIGN KEY (actor_user_id) REFERENCES app_users(user_id),
  INDEX idx_event_card_time (card_id, occurred_at)
) ENGINE=InnoDB;

CREATE TABLE verification_logs (
  verification_log_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  card_id BIGINT UNSIGNED NULL,
  qr_token_id BIGINT UNSIGNED NULL,
  outcome ENUM('valid','expired','cancelled','suspended','lost','revoked','invalid','restricted') NOT NULL,
  channel ENUM('public_qr','officer_lookup','api') NOT NULL,
  request_fingerprint BINARY(32) NULL,
  verified_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_verification_card FOREIGN KEY (card_id) REFERENCES cards(card_id),
  CONSTRAINT fk_verification_token FOREIGN KEY (qr_token_id) REFERENCES qr_verification_tokens(qr_token_id),
  INDEX idx_verification_card_time (card_id, verified_at)
) ENGINE=InnoDB;

CREATE TABLE audit_logs (
  audit_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  actor_user_id BIGINT UNSIGNED NULL,
  action VARCHAR(100) NOT NULL,
  entity_type VARCHAR(80) NOT NULL,
  entity_id VARCHAR(80) NOT NULL,
  before_summary JSON NULL,
  after_summary JSON NULL,
  correlation_id CHAR(36) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_audit_actor FOREIGN KEY (actor_user_id) REFERENCES app_users(user_id),
  INDEX idx_audit_entity (entity_type, entity_id, created_at)
) ENGINE=InnoDB;

CREATE TABLE card_print_jobs (
  print_job_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  card_id BIGINT UNSIGNED NOT NULL,
  template_version VARCHAR(40) NOT NULL,
  status ENUM('queued','rendered','printed','failed','voided') NOT NULL DEFAULT 'queued',
  requested_by_user_id BIGINT UNSIGNED NULL,
  rendered_at DATETIME NULL,
  printed_at DATETIME NULL,
  CONSTRAINT fk_print_card FOREIGN KEY (card_id) REFERENCES cards(card_id),
  CONSTRAINT fk_print_requester FOREIGN KEY (requested_by_user_id) REFERENCES app_users(user_id)
) ENGINE=InnoDB;
