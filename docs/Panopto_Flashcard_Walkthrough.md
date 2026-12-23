# D326 Panopto Flashcard Walkthrough

**Database:** `dvdrental` | **Reporting schema:** `pa_practice`

**Open two pgAdmin Query Tool windows:** `08_panopto_demonstration.sql` and `07_validation.sql`. Both must be connected to the WGU lab's `dvdrental` database. Highlight and execute only the numbered block you are demonstrating. For function/procedure definitions, select through the final `$$;`. For Blocks 04 and 08, select both statements. Keep your webcam and microphone enabled.

## Card 1 | Part A: Business question

**Say:** "Which film categories generate the highest rental revenue each month, and how does that performance change over time? The detailed table lets analysts investigate individual payments; the summary lets managers compare categories and months to inform inventory and promotions."

Revenue means actual payment amounts, attributed to the associated rental month, not the payment date.

**Execute:** Nothing yet.

## Card 2 | Setup: Reporting schema

**Say:** "I'm creating a separate schema for my reporting objects. The source tables stay in public, and my reporting operations write to pa_practice without changing the original data."

**Execute:** Block 01.

**Show:** Successful schema creation, or already exists notice.

## Card 3 | Part B: Transformation function

**Say:** "This function takes a timestamp and returns text formatted as YYYY-MM using TO_CHAR. That gives me a consistent month to group by while preserving the original timestamp."

**Execute:** Block 02 (create function), then Block 03 (test).

**Show:** Ten original rental timestamps alongside their transformed month values, such as `2005-06`.

## Card 4 | Part C: Reporting tables

**Say:** "The detailed table uses payment_id as its primary key, so a payment appears only once. The summary uses rental_month and category_name as a composite primary key to allow one row per month and category. Integers store IDs and counts, timestamp retains the rental date, text types hold labels, and numeric types preserve exact decimal values for revenue."

**Execute:** Block 04 (both CREATE TABLE statements), then Block 05 (table existence check).

**Show:** `pa_practice.rental_detail` and `pa_practice.rental_summary`. Point out their primary keys and data types in Block 04. Block 05 verifies table existence only; it does not return the column definitions or key constraints.

## Card 5 | Part D: Source extraction

**Say:** "I start with payment to measure actual revenue. The inner joins connect payment to rental, rental to inventory, inventory to film, film to film_category, and film_category to category. The table aliases correspond to their names. I also call the function from Part B to create rental_month, and use the actual payment amount rather than the standard rental rate for revenue."

**Execute:** Block 06.

**Show:** The eight extracted fields and 14,596 rows in the tested dataset. If pgAdmin is limiting displayed rows, show the results without claiming the displayed subset is the full row count. The final report count is verified in 07.

## Card 6 | Part E: Trigger creation

**Say:** "NEW gives the trigger function access to the inserted detail row. If the month-category group is new, the function inserts a summary record with a count of one. If it already exists, ON CONFLICT updates the stored count and adds the incoming payment amount, using EXCLUDED.total_revenue. The AFTER INSERT trigger fires once for each inserted detail row."

**Execute:** Block 07 (function), then Block 08 (drop and recreate trigger).

**Show:** Successful trigger function and trigger creation.

## Card 7 | Part E: Single-payment demonstration

**Say:** "To isolate the trigger, I'm clearing both reporting tables and inserting one source payment into the detailed table. I'm not manually inserting into the summary table."

| Block | Execute | Show |
|---|---|---|
| 09 | Truncate report tables | Successful truncate; no source tables touched |
| 10 | Insert one payment | One row inserted |
| 11 | Query detail | 17503, Rules Human, Horror, 2005-06, $7.99 |
| 12 | Query summary | 2005-06, Horror, 1 payment, $7.99 |
| 13 | Compare counts and revenue | 1 / 1 rows; $7.99 / $7.99 |

**Conclude:** "The summary record appeared automatically. Both counts and revenue match. This demonstrates the trigger's initial insert behavior; the full refresh will also exercise updates to existing month-category groups."

## Card 8 | Part F: Stored procedure

**Say:** "The procedure truncates both reporting tables, then uses the extraction logic from Part D to repopulate detail. The existing trigger automatically rebuilds summary as detail rows are inserted. Clearing both tables prevents previous totals from being counted again."

**Execute:** Block 14 (create procedure), then Block 15 (CALL the procedure).

**Show:** Successful procedure execution. Creation alone does not refresh the report. The schedule comment documents the proposed frequency; it does not automate anything by itself.

## Card 9 | Post-Part F: Full-report validation

**Switch to `07_validation.sql`.** Run the five named queries individually, in numerical order, after Block 15. Do not run the one-payment trigger test again before these checks.

| Validation | Say while showing the output | Expected result |
|---|---|---|
| 1 | "Detail stores individual payments; summary stores groups by month and category." | 14,596 detail rows; 64 summary groups |
| 2 | "I'm comparing COUNT(*) from detail to SUM(total_payments) from summary. The revenue sums match as well." | 14,596 payments and $61,312.04 on both sides |
| 3 | "GROUP BY calculates totals from detail and HAVING filters out groups that agree with summary." | Zero rows |
| 4 | "These are the ten highest-revenue month-category combinations across the report, which helps address my business question." | 10 ranked results |
| 5 | "The CTE independently aggregates detail. FULL OUTER JOIN includes groups missing from either table, and IS DISTINCT FROM identifies mismatched counts or revenue even when a value is null." | Zero rows |

**Conclude:** "The matching counts and totals, together with zero discrepancies at the group level, confirm that the summary accurately reflects the detailed report."

Validation 5 is stronger than Validation 3 because the latter uses an inner join and can exclude missing groups. These queries reconcile the two reporting tables to each other; earlier source-extraction checks separately established agreement with the source payments.

## Card 10 | Optional: Repeat refresh

**Say:** "Running the refresh again against unchanged source data produces the same counts and revenue. This confirms the refresh does not accumulate old data."

**Execute:** Return to Block 15, then rerun Validations 1 and 2 in `07_validation.sql`.

**Show:** The same 14,596 detail rows, 64 groups, 14,596 payments and $61,312.04 revenue.

## Card 11 | Part F1: Scheduling

**Say:** "I would configure a pgAgent SQL job targeting dvdrental to call the refresh procedure at 2 AM on the first day of every month in the business's local time zone. That's 12 scheduled executions per year and supports monthly management reviews. This was a proposed scheduling configuration, not a job deployed in the lab."

If needed, mention pgAgent is deprecated and supported alternatives should be evaluated for a new production deployment.

**Execute:** Nothing; explain the proposed schedule.

## Close

"I've demonstrated the transformation, table creation, extraction, automatic summary updates, full refresh and reconciliation of the reporting data."

Stop the recording and review the screen capture, voice and webcam before submitting the processed Panopto link.
