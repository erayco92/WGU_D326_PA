-- WGU D326 Advanced Data Management
-- Database: dvdrental (PostgreSQL 13.3 in the tested lab)
-- Report: DVD Rental Revenue by Film Category and Month
-- Script: 08_panopto_demonstration.sql
--
-- Recording companion for original scripts 00 through 06.
-- Highlight ONE numbered block at a time in pgAdmin and execute it.
-- For blocks 04 and 08, select both statements within the block.
-- For function/procedure definitions, select the entire definition,
-- including the closing $$; delimiter. Do not execute the whole file.
--
-- Blocks 09 and 14/15 involve clearing/rebuilding reporting data.
-- Block 09 truncates only pa_practice reporting tables; Block 14
-- defines the procedure and Block 15 runs it. No public tables are
-- modified. Run the trigger test BEFORE the full refresh.
--
-- Expected results are from the previously validated WGU dataset.
-- Then open 07_validation.sql in a separate Query Tool window and
-- execute Validations 1-5 individually. Do not rerun the trigger
-- test after the final refresh unless you refresh the report again.

-- =====================================================================
-- BLOCK 01: SETUP - CREATE REPORTING SCHEMA
-- Source: 00_create_schema.sql
-- Expected: Schema created, or already exists notice.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS pa_practice;

-- =====================================================================
-- BLOCK 02: PART B - CREATE TRANSFORMATION FUNCTION
-- Source: 01_part_b_function.sql
-- Expected: Function created successfully.
-- =====================================================================

CREATE OR REPLACE FUNCTION pa_practice.format_rental_month(
    input_date TIMESTAMP
)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN TO_CHAR(input_date, 'YYYY-MM');
END;
$$;

-- =====================================================================
-- BLOCK 03: PART B - VALIDATE TRANSFORMATION
-- Source: 01_part_b_function.sql
-- Expected: 10 rental timestamps and their YYYY-MM values.
-- =====================================================================

SELECT
    rental_date,
    pa_practice.format_rental_month(rental_date) AS rental_month
FROM public.rental
LIMIT 10;

-- =====================================================================
-- BLOCK 04: PART C - CREATE DETAILED AND SUMMARY TABLES
-- Source: 02_part_c_tables.sql
-- Expected: Both tables created, or already exists notices.
-- =====================================================================

-- Detailed Reporting Table
CREATE TABLE IF NOT EXISTS pa_practice.rental_detail (
    payment_id INTEGER PRIMARY KEY,
    rental_id INTEGER,
    rental_date TIMESTAMP,
    rental_month TEXT,
    film_title VARCHAR(255),
    category_name VARCHAR(25),
    rental_rate NUMERIC(4,2),
    payment_amount NUMERIC(5,2)
);


-- Summary Reporting Table
CREATE TABLE IF NOT EXISTS pa_practice.rental_summary (
    rental_month TEXT NOT NULL,
    category_name VARCHAR(25) NOT NULL,
    total_payments INTEGER NOT NULL DEFAULT 0,
    total_revenue NUMERIC(12,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (rental_month, category_name)
);

-- =====================================================================
-- BLOCK 05: PART C - VERIFY REPORTING TABLES EXIST
-- Source: 02_part_c_tables.sql
-- Expected: rental_detail and rental_summary in pa_practice.
-- =====================================================================

SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema = 'pa_practice'
ORDER BY table_name;

-- =====================================================================
-- BLOCK 06: PART D - EXTRACT SOURCE DATA
-- Source: 03_part_d_extraction.sql
-- Expected: 14,596 rows in the previously tested WGU dataset.
-- =====================================================================

SELECT
    p.payment_id,
    r.rental_id,
    r.rental_date,
    pa_practice.format_rental_month(r.rental_date) AS rental_month,
    f.title AS film_title,
    c.name AS category_name,
    f.rental_rate,
    p.amount AS payment_amount
FROM public.payment AS p
INNER JOIN public.rental AS r
    ON p.rental_id = r.rental_id
INNER JOIN public.inventory AS i
    ON r.inventory_id = i.inventory_id
INNER JOIN public.film AS f
    ON i.film_id = f.film_id
INNER JOIN public.film_category AS fc
    ON f.film_id = fc.film_id
INNER JOIN public.category AS c
    ON fc.category_id = c.category_id
ORDER BY p.payment_id;

-- =====================================================================
-- BLOCK 07: PART E - CREATE TRIGGER FUNCTION
-- Source: 04_part_e_trigger.sql
-- Expected: Trigger function created successfully.
-- =====================================================================

CREATE OR REPLACE FUNCTION pa_practice.update_rental_summary()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO pa_practice.rental_summary (
        rental_month,
        category_name,
        total_payments,
        total_revenue
    )
    VALUES (
        NEW.rental_month,
        NEW.category_name,
        1,
        NEW.payment_amount
    )
    ON CONFLICT (rental_month, category_name)
    DO UPDATE SET
        total_payments = rental_summary.total_payments + 1,
        total_revenue = rental_summary.total_revenue
                        + EXCLUDED.total_revenue;

    RETURN NEW;
END;
$$;

-- =====================================================================
-- BLOCK 08: PART E - CREATE AFTER INSERT TRIGGER
-- Source: 04_part_e_trigger.sql
-- Expected: Trigger created successfully; a first-run drop notice is normal.
-- =====================================================================

DROP TRIGGER IF EXISTS trg_update_rental_summary
ON pa_practice.rental_detail;

CREATE TRIGGER trg_update_rental_summary
AFTER INSERT ON pa_practice.rental_detail
FOR EACH ROW
EXECUTE FUNCTION pa_practice.update_rental_summary();

-- =====================================================================
-- BLOCK 09: PART E TEST - CLEAR REPORTING DATA
-- Source: 05_part_e_trigger_test.sql, Step 1
-- Expected: Both report tables empty; public source data unchanged.
-- =====================================================================

TRUNCATE TABLE
    pa_practice.rental_detail,
    pa_practice.rental_summary;

-- =====================================================================
-- BLOCK 10: PART E TEST - INSERT ONE PAYMENT
-- Source: 05_part_e_trigger_test.sql, Step 2
-- Expected: One detail row inserted; trigger automatically updates summary.
-- =====================================================================

INSERT INTO pa_practice.rental_detail (
    payment_id,
    rental_id,
    rental_date,
    rental_month,
    film_title,
    category_name,
    rental_rate,
    payment_amount
)
SELECT
    p.payment_id,
    r.rental_id,
    r.rental_date,
    pa_practice.format_rental_month(r.rental_date),
    f.title,
    c.name,
    f.rental_rate,
    p.amount
FROM public.payment AS p
INNER JOIN public.rental AS r
    ON p.rental_id = r.rental_id
INNER JOIN public.inventory AS i
    ON r.inventory_id = i.inventory_id
INNER JOIN public.film AS f
    ON i.film_id = f.film_id
INNER JOIN public.film_category AS fc
    ON f.film_id = fc.film_id
INNER JOIN public.category AS c
    ON fc.category_id = c.category_id
ORDER BY p.payment_id
LIMIT 1;

-- =====================================================================
-- BLOCK 11: PART E TEST - DISPLAY DETAIL RECORD
-- Source: 05_part_e_trigger_test.sql, Step 3
-- Expected: One row: payment 17503; Rules Human; Horror; 2005-06; 7.99.
-- =====================================================================

SELECT *
FROM pa_practice.rental_detail;

-- =====================================================================
-- BLOCK 12: PART E TEST - DISPLAY SUMMARY RECORD
-- Source: 05_part_e_trigger_test.sql, Step 4
-- Expected: One row: 2005-06; Horror; total_payments 1; total_revenue 7.99.
-- =====================================================================

SELECT *
FROM pa_practice.rental_summary;

-- =====================================================================
-- BLOCK 13: PART E TEST - COMPARE COUNTS AND REVENUE
-- Source: 05_part_e_trigger_test.sql, Step 5
-- Expected: detail_count 1; summary_count 1; both revenue totals 7.99.
-- =====================================================================

SELECT
    (SELECT COUNT(*)
     FROM pa_practice.rental_detail) AS detail_count,

    (SELECT COUNT(*)
     FROM pa_practice.rental_summary) AS summary_count,

    (SELECT SUM(payment_amount)
     FROM pa_practice.rental_detail) AS detail_revenue,

    (SELECT SUM(total_revenue)
     FROM pa_practice.rental_summary) AS summary_revenue;

-- =====================================================================
-- BLOCK 14: PART F - CREATE REFRESH PROCEDURE
-- Source: 06_part_f_refresh_procedure.sql
-- Expected: Procedure created successfully; report is not refreshed yet.
-- =====================================================================

-- Refresh Schedule:
-- Execute on the first day of each month at 2:00 AM
-- in the business's local time zone.
-- This results in 12 scheduled refreshes per year.
-- Each execution performs a full historical refresh.
CREATE OR REPLACE PROCEDURE pa_practice.refresh_rental_report()
LANGUAGE plpgsql
AS $$
BEGIN

    -- Step 1: Clear both reporting tables.

    TRUNCATE TABLE
        pa_practice.rental_detail,
        pa_practice.rental_summary;


    -- Step 2: Extract source data and populate detail table.

    INSERT INTO pa_practice.rental_detail (
        payment_id,
        rental_id,
        rental_date,
        rental_month,
        film_title,
        category_name,
        rental_rate,
        payment_amount
    )
    SELECT
        p.payment_id,
        r.rental_id,
        r.rental_date,
        pa_practice.format_rental_month(r.rental_date),
        f.title,
        c.name,
        f.rental_rate,
        p.amount
    FROM public.payment AS p
    INNER JOIN public.rental AS r
        ON p.rental_id = r.rental_id
    INNER JOIN public.inventory AS i
        ON r.inventory_id = i.inventory_id
    INNER JOIN public.film AS f
        ON i.film_id = f.film_id
    INNER JOIN public.film_category AS fc
        ON f.film_id = fc.film_id
    INNER JOIN public.category AS c
        ON fc.category_id = c.category_id;

    -- Step 3:
    -- The AFTER INSERT trigger automatically populates
    -- rental_summary for each inserted detail record.

END;
$$;

-- =====================================================================
-- BLOCK 15: PART F - EXECUTE REFRESH PROCEDURE
-- Source: 06_part_f_refresh_procedure.sql (uncommented CALL)
-- Expected: Procedure completes; both report tables are rebuilt.
-- =====================================================================

CALL pa_practice.refresh_rental_report();

-- =====================================================================
-- NEXT: Open 07_validation.sql in a second Query Tool window.
-- Run Validations 1 through 5 individually.
-- Expected: 14,596 detailed records; 64 summary groups;
-- 14,596 total payments and 61,312.04 revenue in both tables;
-- zero discrepancies in Validations 3 and 5.
-- Optional: repeat Block 15, then Validations 1 and 2.
-- Part F1: Explain proposed pgAgent monthly schedule verbally.
-- =====================================================================
