-- ============================================================================
-- Reference SQL Script for PostgreSQL `Emp` Table
-- ============================================================================
-- Use this script ONLY if you need to create/seed the table or compare columns.
-- If your `Emp` table already exists, backend/api.php auto-detects common
-- column names (id/emp_id, name/emp_name, joining_date/hire_date,
-- is_active/active/status, etc.) via PostgreSQL information_schema.columns.
--
-- To inspect your existing table columns in psql:
--   \d "Emp"
--   SELECT * FROM "Emp" LIMIT 10;
-- ============================================================================

CREATE TABLE IF NOT EXISTS "Emp" (
    id           SERIAL PRIMARY KEY,
    name         VARCHAR(120) NOT NULL,
    email        VARCHAR(160) UNIQUE,
    department   VARCHAR(80)  DEFAULT 'Engineering',
    designation  VARCHAR(100) DEFAULT 'Software Engineer',
    salary       NUMERIC(12, 2),
    joining_date DATE         NOT NULL,
    is_active    BOOLEAN      NOT NULL DEFAULT TRUE
);

-- Sample seed data covering all 4 highlight scenarios:
--   1. Active & > 5 years    -> HIGHLIGHTED GREEN
--   2. Active & <= 5 years   -> Normal card
--   3. Inactive & > 5 years  -> Normal / muted card (NOT green)
--   4. Inactive & <= 5 years -> Normal / muted card (NOT green)
INSERT INTO "Emp" (name, email, department, designation, salary, joining_date, is_active)
VALUES
    ('Arjun Mehta',    'arjun.mehta@company.com',    'Engineering', 'Principal Engineer',  145000, '2018-03-15', TRUE),
    ('Priya Nair',     'priya.nair@company.com',     'Product',     'Senior PM',           132000, '2019-11-01', TRUE),
    ('Karthik Rao',    'karthik.rao@company.com',    'Design',      'Lead Designer',       118000, '2020-07-20', TRUE),
    ('Sneha Iyer',     'sneha.iyer@company.com',     'Engineering', 'Flutter Developer',    96000, '2023-02-10', TRUE),
    ('Rohan Kulkarni', 'rohan.kulkarni@company.com', 'Backend',     'PHP/Laravel Dev',      92000, '2024-06-05', TRUE),
    ('Meera Sharma',   'meera.sharma@company.com',   'HR',          'HR Manager',          105000, '2017-04-12', FALSE),
    ('Vikram Patel',   'vikram.patel@company.com',   'QA',          'QA Engineer',          78000, '2022-09-18', FALSE),
    ('Ananya Das',     'ananya.das@company.com',     'Operations',  'Operations Lead',     110000, '2021-12-24', TRUE)
ON CONFLICT (email) DO NOTHING;

-- ============================================================================
-- Manager Authentication Tables (also auto-created by backend/api.php)
-- Demo login: manager@company.com / password123 (stored as bcrypt hash)
-- ============================================================================
CREATE TABLE IF NOT EXISTS managers (
    id            SERIAL PRIMARY KEY,
    name          VARCHAR(120) NOT NULL,
    email         VARCHAR(160) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(60)  NOT NULL DEFAULT 'Manager',
    created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS manager_sessions (
    id          SERIAL PRIMARY KEY,
    manager_id  INTEGER      NOT NULL REFERENCES managers(id) ON DELETE CASCADE,
    token_hash  CHAR(64)     UNIQUE NOT NULL,
    expires_at  TIMESTAMP    NOT NULL,
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);
