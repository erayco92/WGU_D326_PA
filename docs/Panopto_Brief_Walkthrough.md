# D326 Panopto Brief Walkthrough
Hello, my name is Eduardo Chumpitaz-Rayco and this is my Performance Assessment submission for D326 Advanced Data Management. Today I will be demonstrating in pgAdmin4 inside the labs on demand environment.  
**Report:** Monthly DVD Rental Revenue by Film Category

## Card 1 | Requirement A: Business report

**Say:**

"For requirement A, the business report I chose to create from the DVD rental dataset is Monthly DVD Rental Revenue by Film Category. I want to determine which film categories generate the highest rental revenue each month and how that performance changes over time.

The detailed table provides individual payments for analysts to investigate, while the summary table groups payment counts and revenue by rental month and film category. Management can use this information to make informed inventory and promotional decisions."

**Transition:** "Before creating the SQL objects, I'll set up a dedicated reporting schema."

## Card 2 | Schema setup

**Say:**

"I'm creating a dedicated schema called pa_practice within the existing dvdrental database. This provides logical separation between my reporting objects and the original source objects in the public schema, without requiring a separate database."

**Execute:** Block 01.

**Show:** Successful creation or an already-exists notice.

**Transition:** "With that in place, I can begin the data transformation."

## Card 3 | Requirement B: User-defined function

**Say:**

"For requirement B, I created a user-defined function called format_rental_month that accepts a timestamp and uses PostgreSQL's built-in TO_CHAR function to return a formatted year and month. This allows me to group payments by month and year while retaining the original rental timestamp in the detailed table."

**Execute:**
- Block 02: Create the function.
- Block 03: Test it against ten rental records.

**Show:** Ten original timestamps alongside their transformed rental months.

**Transition:** "The function is now working, so I can create the two reporting tables that will use it."

## Card 4 | Requirement C: Reporting tables

**Say:**

"For requirement C, these SQL statements create the detailed and summary tables. The detailed table uses payment_id as its primary key to prevent duplicate payment records. The summary table uses rental_month and category_name as a composite primary key, allowing one row for each month and category combination."

**Execute:**
- Block 04: Create both reporting tables.
- Block 05: Verify that both tables exist.

**Show:** `rental_detail` and `rental_summary` in the reporting schema. Point out their primary keys in the creation statements; Block 05 verifies table existence.

**Transition:** "Now that the tables are defined, I need to retrieve the source data that will populate them."

## Card 5 | Requirement D: Raw data extraction

**Say:**

"For requirement D, I wrote a SELECT query to extract the raw data needed for my detailed report. I start with the payment table and use INNER JOIN operations to retrieve related information from six source tables.

I've assigned aliases based on their respective table names to improve readability, and I've included an alias reference table in my written assessment for clarity.

I also call the user-defined function from requirement B to produce the reporting month. The actual payment amount, rather than the standard rental rate, is used to calculate revenue."

**Execute:** Block 06.

**Show:** The eight extracted columns and sample records. The previously validated dataset contains 14,596 payments; pgAdmin may limit the number displayed.

**Transition:** "Now that I have the detailed data, I need a way to automatically maintain the summary table as new records are inserted."

## Card 6 | Requirement E: Trigger creation

**Say:**

"For requirement E, I created a trigger that automatically updates the summary table whenever a payment is inserted into the detailed table.

The trigger function uses NEW to access the inserted record. It either creates a new month and category group or uses ON CONFLICT to increment the existing payment count and add the incoming amount, represented by EXCLUDED.total_revenue.

The AFTER INSERT trigger executes the function once for each inserted detail row."

**Execute:**
- Block 07: Create the trigger function.
- Block 08: Drop any existing trigger and create the AFTER INSERT trigger.

**Show:** Successful execution of both blocks.

**Transition:** "Now that the trigger is active, I'll insert a single payment to demonstrate that the summary table updates automatically."

## Card 7 | Requirement E: Trigger test

**Say:**

"To demonstrate that the trigger works independently, I'll clear both reporting tables and insert one payment from the source data into the detailed table. Notice that I'm not manually inserting anything into the summary table."

**Execute and show each block individually:**

| Block | Execute | Expected output |
|---|---|---|
| 09 | Truncate both reporting tables | Success; source tables unchanged |
| 10 | Insert one payment using LIMIT 1 | One row inserted |
| 11 | Query detailed table | Payment 17503, Rules Human, Horror, 2005-06, $7.99 |
| 12 | Query summary table | 2005-06, Horror, one payment, $7.99 |
| 13 | Compare counts and revenue | 1 and 1; $7.99 and $7.99 |

**Explain:** "The summary was populated automatically, and the payment count and revenue match. This confirms that the trigger works."

**Transition:** "Now I'll use the trigger to build the full report through a stored procedure."

## Card 8 | Requirement F: Stored procedure

**Say:**

"For requirement F, I created a stored procedure that refreshes both reporting tables. It first truncates the detailed and summary tables so old data isn't counted again, then uses the extraction query from requirement D to repopulate the detailed table.

Because the trigger from requirement E is active, the summary table is automatically rebuilt as each payment is inserted. This avoids having to populate the summary separately."

**Execute:**
- Block 14: Create the stored procedure.
- Block 15: Execute `CALL pa_practice.refresh_rental_report();`.

**Show:** Successful procedure creation and execution. The CALL runs the refresh.

**Transition:** "With the full report now populated, I'll validate the results."

## Card 9 | Post-Part F: Report validation

Switch to `07_validation.sql` and execute the five queries individually. Do not rerun the single-payment trigger test before completing these checks.

### Validation 1: Row counts

**Say:** "First, I'll verify how many physical rows each reporting table contains. The summary has fewer rows because it groups payments by month and category."

**Execute:** Validation 1.

**Show:** 14,596 detailed rows and 64 summary groups.

**Transition:** "The actual number of payments represented by both should still match."

### Validation 2: Payment counts and revenue

**Say:** "I'm comparing COUNT(*) from the detailed table with SUM(total_payments) from the summary, and comparing the two revenue totals."

**Execute:** Validation 2.

**Show:** 14,596 payments and $61,312.04 in both tables.

**Transition:** "The overall totals match, so I'll check the individual groups."

### Validation 3: Group-level reconciliation

**Say:** "This query uses GROUP BY to independently calculate totals for matching month and category groups, and HAVING to identify any differences from the summary."

**Execute:** Validation 3.

**Show:** Zero rows, meaning no discrepancies in the matched groups.

**Transition:** "I'll now display an example of the completed business report."

### Validation 4: Business report results

**Say:** "By ordering total revenue in descending order and limiting the results to ten, I can display the highest-revenue month and category combinations across the report."

**Execute:** Validation 4.

**Show:** Ten ranked records. Point out a visible category, month, and revenue value.

**Transition:** "Finally, I'll check for missing or unexpected groups as well."

### Validation 5: Comprehensive reconciliation

**Say:** "The CTE calculates the detail totals independently, and a FULL OUTER JOIN includes groups that might exist on only one side. IS DISTINCT FROM detects mismatched counts or revenue, including differences involving null values."

**Execute:** Validation 5. Select the complete WITH statement.

**Show:** Zero rows, meaning no discrepancies were identified.

**Explain:** "These results confirm that the detailed and summary tables reconcile."

**Transition:** "The final requirement is how I would automate the refresh." Continue to Card 11, or use the optional Card 10 first.

## Card 10 | Optional: Repeat the refresh

**Say:** "Running the procedure again against unchanged source data should produce the same results without accumulating duplicate records or revenue."

**Execute:** Block 15 again, then Validations 1 and 2 in `07_validation.sql`.

**Show:** Unchanged row counts, payment counts, and revenue.

**Transition:** "The refresh is repeatable. I'll finish with the scheduling approach."

## Card 11 | Requirement F1: Scheduling

**Say:**

"For requirement F1, I would use pg_cron, a PostgreSQL extension that allows SQL commands and stored procedures to be scheduled using cron expressions. Although pgAgent was traditionally used for PostgreSQL job scheduling, it has been deprecated in favor of alternatives such as pg_cron.

I would configure a scheduled job to execute my stored procedure at 2 AM on the first day of each month, providing twelve automated report refreshes per year."

SELECT cron.schedule_in_database(
    'monthly_rental_report_refresh',
    '0 2 1 * *',
    'CALL pa_practice.refresh_rental_report();',
    'dvdrental'
);

**Execute:** Nothing. Optionally point to the schedule comment in Block 14 and CALL in Block 15.

**Show:** The procedure's documented schedule and the command that would be scheduled.


## Closing

"I've demonstrated the SQL components used to create and refresh the report, and the validation results confirm that the detailed and summary payment counts and revenue reconcile. This completes my demonstration."

