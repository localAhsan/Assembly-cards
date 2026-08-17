USE assembly_card_studio;

INSERT INTO card_types (code, type_name, description) VALUES
  ('employee-serving', 'Serving employee', 'Assembly employee currently in service'),
  ('employee-retired', 'Retired employee', 'Former Assembly employee'),
  ('mpa', 'MPA', 'Member of the Provincial Assembly'),
  ('ex-mpa', 'Ex-MPA', 'Former Member of the Provincial Assembly'),
  ('press', 'Press / media', 'Media and press credential'),
  ('press-gallery', 'Press gallery', 'Assembly press gallery credential'),
  ('visitor', 'Visitor', 'Visitor or Speaker Box credential'),
  ('temp-staff', 'Temporary staff', 'Temporary Assembly staff');

INSERT INTO persons (full_name, cnic, contact_info) VALUES
  ('Muhammad Akram', '35202-2315649-2', '0300-0000001'),
  ('Zain Dilawaiz', '31105-8479629-3', '0300-0000002'),
  ('Ayesha Khan', '35202-5400416-1', '0300-0000003');

INSERT INTO cards (card_no, person_id, type_id, issue_date, expiry_date, status, qr_token) VALUES
  ('AC-00028', 1, 1, '2025-10-09', '2027-09-27', 'active', '4f9e4b67-1111-4b1b-9222-000000000028'),
  ('AC-00254', 2, 5, '2026-03-15', '2027-03-15', 'active', '4f9e4b67-2222-4b1b-9222-000000000254'),
  ('AC-00316', 3, 7, '2026-08-12', '2026-08-12', 'active', '4f9e4b67-3333-4b1b-9222-000000000316');

INSERT INTO employee_card_details (card_id, employment_status, designation, employee_type)
VALUES (1, 'serving', 'Proof Reader', 'Secretariat');
INSERT INTO press_card_details (card_id, press_category, reporter_name, media_organization)
VALUES (2, 'press', 'Zain Dilawaiz', 'Press Times');
INSERT INTO visitor_card_details (card_id, issued_for, designation, department, visit_date)
VALUES (3, 'Speaker’s Box', 'Visitor', 'Provincial Assembly', '2026-08-12');
