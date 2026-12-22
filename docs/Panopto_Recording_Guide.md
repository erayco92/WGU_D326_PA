# WGU D326: Panopto Recording Guide

**Database:** PostgreSQL 13.3, `dvdrental`  
**Reporting schema:** `pa_practice`  
**Report:** DVD Rental Revenue by Film Category and Month

Before recording, connect to the WGU lab in pgAdmin, open the SQL scripts from `WGU_D326_PA`, and confirm your screen, webcam, and microphone are enabled. Use the talking points below as prompts rather than reading them word for word.

## 1. Part A: Business question and report design

- **Business question:** Which film categories generate the highest total rental revenue each month, and how does their revenue performance change over time?
- The goal is to help management compare categories and make more informed inventory and promotion decisions.
- The detailed table contains one row per payment, including the rental timestamp, film, category, standard rental rate, and actual payment amount. Analysts can use it to investigate individual transactions.
- The summary table contains one row per rental month and film category, with the total payment count and revenue. Management can compare performance without reviewing thousands of records.
- Revenue is based on the actual payment amount and attributed to the month of the associated rental, not the payment date. I keep the original rental timestamp for more detailed analysis.
- The report will refresh on the first day of each month at 2:00 AM local business time.

## 2. Setup: Reporting schema

**Run:** `sql/00_create_schema.sql`

- `CREATE SCHEMA IF NOT EXISTS pa_practice` creates a separate namespace for the reporting objects if it does not already exist.
- I read the original data from `public` and create or refresh report objects in `pa_practice`. This keeps my reporting operations separate from the source tables.
- If the schema already exists, this statement does not delete or reset it.

## 3. Part B: User-defined transformation function

**Run:** `sql/01_part_b_function.sql`, then its function test.

- `format_rental_month(input_date TIMESTAMP)` accepts a rental timestamp and returns a `TEXT` value.
- `TO_CHAR(input_date, 'YYYY-MM')` removes the day and time from the reporting value. Including the year prevents the same month in different years from being grouped together.
- `RETURNS TEXT` defines the output type, and `LANGUAGE plpgsql` identifies the procedural language.

**Show:** An original rental timestamp alongside its transformed month, such as `2005-06`. The source timestamp remains unchanged.

## 4. Part C: Detailed and summary tables

**Run:** `sql/02_part_c_tables.sql`, then the table and constraint verification queries.

- `rental_detail` has eight columns. Its primary key is `payment_id`, so each payment can appear only once.
- `rental_summary` has four columns. Its composite primary key combines `rental_month` and `category_name`, so there is only one summary row for each month and category.
- `INTEGER` stores IDs and counts; `TIMESTAMP` preserves the rental date and time; `TEXT` and `VARCHAR` store month labels and names.
- `NUMERIC(4,2)` and `NUMERIC(5,2)` store rates and payment amounts with exact decimal precision. `NUMERIC(12,2)` provides more capacity for accumulated revenue.
- In the metadata query, `tc` means `table_constraints` and `kcu` means `key_column_usage`. I use these aliases to identify which columns belong to each primary key.

**Show:** Both reporting tables, their 12 column definitions, and three primary-key column entries: `payment_id`, `rental_month`, and `category_name`.

## 5. Part D: Source data extraction

**Run:** `sql/03_part_d_extraction.sql`

- I start with `payment` because the report measures actual revenue. The five inner joins retrieve the related rental and film information.
- The join keys connect the six tables in this order:
  - `payment (p)` to `rental (r)` through `rental_id`.
  - `rental (r)` to `inventory (i)` through `inventory_id`.
  - `inventory (i)` to `film (f)` through `film_id`.
  - `film (f)` to `film_category (fc)` through `film_id`.
  - `film_category (fc)` to `category (c)` through `category_id`.
- The aliases correspond to the table names. They make column references shorter and clearer.
- The query calls the function from Part B to produce `rental_month`. Column aliases such as `p.amount AS payment_amount` match the reporting field names.
- `f.rental_rate` is the standard rental price; `p.amount` is the actual payment used to calculate revenue.
- `INNER JOIN` returns matching records. I checked the extraction against the source so I could verify that the joins did not omit or duplicate payments in this dataset.

**Show:** The eight extracted fields. The validated extraction contained 14,596 rows, 14,596 unique payment IDs, and $61,312.04 in actual payments, matching the source.

## 6. Part E: Trigger function and trigger

**Run:** `sql/04_part_e_trigger.sql`

- `update_rental_summary()` is a trigger function that returns the `TRIGGER` type.
- `NEW` refers to the detail record that was just inserted. I use its rental month, category, and payment amount to maintain the summary.
- The function attempts to insert a summary row with a payment count of one and the incoming payment amount.
- If that month and category already exist, `ON CONFLICT` uses the composite primary key and runs `DO UPDATE` instead of creating a duplicate summary row.
- `rental_summary.total_payments + 1` increments the existing count. Adding `EXCLUDED.total_revenue` adds the incoming payment to the existing revenue total.
- `AFTER INSERT ... FOR EACH ROW` fires once for every inserted detail row. This means the trigger also works when the refresh procedure inserts thousands of rows at once.
- `RETURN NEW` returns the inserted row from the trigger function. PostgreSQL ignores the return value for an AFTER trigger.

### Demonstrate the trigger

**Run:** `sql/05_part_e_trigger_test.sql`, one step at a time.

1. Truncate both reporting tables. No source tables are changed.
2. Insert a single payment into the detailed table.
3. Query the detailed table, then the summary table.
4. Compare the counts and revenue.

**Explain:** I only inserted data into the detailed table. The summary record appeared automatically because the trigger fired.

| Observed test result | Value |
|---|---|
| Payment ID | 17503 |
| Film | Rules Human |
| Month / category | 2005-06 / Horror |
| Detail / summary payment count | 1 / 1 |
| Detail / summary revenue | $7.99 / $7.99 |

The single-payment test demonstrates the initial insert path. The full refresh also exercises the conflict/update path for existing month-category combinations.

## 7. Part F: Stored procedure

**Run:** `sql/06_part_f_refresh_procedure.sql`

- `CREATE OR REPLACE PROCEDURE` defines a stored procedure, not a function. It is executed using `CALL`.
- `TRUNCATE TABLE` clears both reporting tables before reloading the data. Clearing both prevents old totals from being counted again.
- `INSERT INTO ... SELECT` uses the extraction logic from Part D to repopulate the detailed table. The column order matches the target fields.
- The trigger from Part E remains enabled and automatically rebuilds the summary as each detail row is inserted. I do not need a second manual aggregation statement.
- This is a full historical refresh, so changes to earlier source records are reflected on the next run. The trigger itself handles inserts, not updates or deletes.
- The schedule in the procedure comment documents the frequency; it does not schedule the execution on its own.

**Execute separately:**

```sql
CALL pa_practice.refresh_rental_report();
```

## 8. Validate the full report

**Run:** `sql/07_validation.sql`, query by query.

| Check | Talking point | Validated result |
|---|---|---|
| Row counts | `COUNT(*)` counts physical report rows. Each summary row represents an entire month-category group. | 14,596 detail rows; 64 summary rows |
| Payment counts and revenue | `COUNT(*)` on detail must equal `SUM(total_payments)` on summary. Compare `SUM(payment_amount)` with `SUM(total_revenue)`. | 14,596 payments and $61,312.04 on both sides |
| Grouped comparison | Aggregate detail records with `GROUP BY` and use `HAVING` to identify inconsistent group totals. | No discrepancies |
| Revenue ranking | `ORDER BY total_revenue DESC LIMIT 10` displays the ten highest-revenue month-category groups. | Ranked results displayed |
| Comprehensive reconciliation | The CTE independently groups detailed payments by month and category. `FULL OUTER JOIN` includes groups that exist on only one side. `COALESCE` displays the available group keys, and `IS DISTINCT FROM` detects mismatches even when a value is null. | 0 rows |

- The aliases `d` and `s` represent the calculated detail totals and stored summary totals.
- Zero rows in the discrepancy query is the expected result, not a failed query.
- As a business example, Sports generated $2,281.03 in July 2005 and $1,962.68 in August. Management can use this comparison to investigate changes in performance.

**Repeat:** Run the procedure again, then repeat the row-count and payment/revenue checks. The same results confirm that refreshing unchanged source data does not duplicate records or inflate revenue.

## 9. Part F1: Automating the refresh

- I would use pgAgent where it is available. I would configure an enabled SQL job step targeting `dvdrental` that calls `pa_practice.refresh_rental_report()`.
- I would schedule it for 2:00 AM on the first day of each month in the business's local time zone, for 12 scheduled executions per year.
- This supports monthly management reviews and runs outside normal business hours.
- I would verify that the scheduler is running, the time zone and database permissions are correct, and job history is monitored for failures.
- This is a proposed configuration, not a scheduling job that I installed or tested in the lab. For a new production deployment, I would evaluate supported alternatives because pgAgent has been deprecated.

## 10. Close the recording

The report now connects the original payment records to the rental month and film category. The transformation, trigger, and stored procedure work together to maintain the report, and the validation confirms that its payment counts and revenue reconcile to the source data.

Stop the recording, confirm that your face, narration, and screen are visible, and submit the processed Panopto URL with the written assessment.
