USE assembly_card_studio;

-- 1. Confirm all tables and the registry view were created.
SHOW FULL TABLES;

-- 2. Read the seeded registry records.
SELECT * FROM v_card_registry ORDER BY card_id;

-- 3. Verify a credential by QR token (the endpoint will use this query).
SELECT card_no, full_name, card_type, status, expiry_date
FROM v_card_registry
WHERE qr_token = '4f9e4b67-1111-4b1b-9222-000000000028';

-- 4. Find cards that are currently active and not expired.
SELECT * FROM v_card_registry
WHERE status = 'active' AND (expiry_date IS NULL OR expiry_date >= CURDATE());
