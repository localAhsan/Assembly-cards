-- Assembly Card Studio - MySQL 8.0 schema
-- Import this file first. It creates a normalized version of the supplied ERD.

CREATE DATABASE IF NOT EXISTS assembly_card_studio
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE assembly_card_studio;

CREATE TABLE card_types (
  type_id TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(40) NOT NULL UNIQUE,
  type_name VARCHAR(100) NOT NULL,
  description VARCHAR(255) NULL
) ENGINE=InnoDB;

CREATE TABLE persons (
  person_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(150) NOT NULL,
  cnic VARCHAR(20) NOT NULL UNIQUE,
  photo_url VARCHAR(500) NULL,
  contact_info VARCHAR(255) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE addresses (
  address_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  person_id BIGINT UNSIGNED NOT NULL,
  house_no VARCHAR(100) NULL,
  street VARCHAR(150) NULL,
  city VARCHAR(100) NOT NULL DEFAULT 'Lahore',
  CONSTRAINT fk_addresses_person FOREIGN KEY (person_id)
    REFERENCES persons(person_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE cards (
  card_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  card_no VARCHAR(30) NOT NULL UNIQUE,
  person_id BIGINT UNSIGNED NOT NULL,
  type_id TINYINT UNSIGNED NOT NULL,
  issue_date DATE NOT NULL,
  expiry_date DATE NULL,
  status ENUM('active', 'expired', 'suspended', 'revoked', 'returned') NOT NULL DEFAULT 'active',
  qr_token CHAR(36) NOT NULL UNIQUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_cards_person FOREIGN KEY (person_id) REFERENCES persons(person_id),
  CONSTRAINT fk_cards_type FOREIGN KEY (type_id) REFERENCES card_types(type_id),
  INDEX idx_cards_status (status),
  INDEX idx_cards_expiry (expiry_date)
) ENGINE=InnoDB;

CREATE TABLE card_backsides (
  card_id BIGINT UNSIGNED PRIMARY KEY,
  building_image_url VARCHAR(500) NULL,
  instructions TEXT NULL,
  return_address VARCHAR(500) NULL,
  CONSTRAINT fk_backsides_card FOREIGN KEY (card_id)
    REFERENCES cards(card_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- One specialised record is attached to each card where the card type requires it.
CREATE TABLE employee_card_details (
  card_id BIGINT UNSIGNED PRIMARY KEY,
  employment_status ENUM('serving', 'retired', 'temporary') NOT NULL,
  designation VARCHAR(150) NOT NULL,
  employee_type VARCHAR(100) NULL,
  retirement_date DATE NULL,
  working_under VARCHAR(150) NULL,
  CONSTRAINT fk_employee_details_card FOREIGN KEY (card_id)
    REFERENCES cards(card_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE mpa_card_details (
  card_id BIGINT UNSIGNED PRIMARY KEY,
  designation VARCHAR(150) NOT NULL DEFAULT 'Member Provincial Assembly',
  constituency_code VARCHAR(50) NOT NULL,
  constituency VARCHAR(150) NOT NULL,
  retirement_date DATE NULL,
  signature_url VARCHAR(500) NULL,
  CONSTRAINT fk_mpa_details_card FOREIGN KEY (card_id)
    REFERENCES cards(card_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE press_card_details (
  card_id BIGINT UNSIGNED PRIMARY KEY,
  press_category ENUM('press', 'press_gallery', 'media') NOT NULL DEFAULT 'press',
  reporter_name VARCHAR(150) NOT NULL,
  media_organization VARCHAR(200) NOT NULL,
  CONSTRAINT fk_press_details_card FOREIGN KEY (card_id)
    REFERENCES cards(card_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE visitor_card_details (
  card_id BIGINT UNSIGNED PRIMARY KEY,
  issued_for VARCHAR(200) NOT NULL,
  designation VARCHAR(150) NULL,
  department VARCHAR(150) NULL,
  visit_date DATE NOT NULL,
  CONSTRAINT fk_visitor_details_card FOREIGN KEY (card_id)
    REFERENCES cards(card_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- A view suitable for a registry/search API.
CREATE OR REPLACE VIEW v_card_registry AS
SELECT c.card_id, c.card_no, ct.code AS card_type, ct.type_name, p.full_name,
       p.cnic, c.issue_date, c.expiry_date, c.status, c.qr_token,
       COALESCE(e.designation, m.designation, v.designation, 'Reporter') AS designation,
       COALESCE(pr.media_organization, m.constituency, v.issued_for, e.working_under) AS organization
FROM cards c
JOIN persons p ON p.person_id = c.person_id
JOIN card_types ct ON ct.type_id = c.type_id
LEFT JOIN employee_card_details e ON e.card_id = c.card_id
LEFT JOIN mpa_card_details m ON m.card_id = c.card_id
LEFT JOIN press_card_details pr ON pr.card_id = c.card_id
LEFT JOIN visitor_card_details v ON v.card_id = c.card_id;
