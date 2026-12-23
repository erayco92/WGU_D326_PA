# D326 Panopto Flashcard Walkthrough

**Database:** `dvdrental` | **Reporting schema:** `pa_practice`  
**Report:** DVD Rental Revenue by Film Category and Month

## Before recording

- Open `08_panopto_demonstration.sql` in one pgAdmin Query Tool window and `07_validation.sql` in another. Both must connect to `dvdrental` in the WGU lab.
- Highlight and execute only the numbered block being demonstrated. For Blocks 04 and 08, select both statements. For function and procedure definitions, select the entire definition through the closing `$$;`.
- Keep your webcam, microphone, and screen capture enabled. Use the talking points as prompts, pause between sections as needed, and retain the actual execution and output in the final video.

---

## Card 1 | Part A: Business question and report design

**Talking points**

"For requirement A, the business report I chose to create from the DVD rental dataset is DVD Rental Revenue by Film Category and Month. The purpose of this report is to answer a specific business question: which film categories generate the highest rental revenue each month, and how does their performance change over time?

I've designed two reporting tables that serve different purposes. The detailed table contains individual payment transactions, including the film, category, rental date, standard rental rate, and actual amount paid. Analysts can use these records to investigate changes in revenue.

The summary table groups those payments by rental month and film category. It presents the total number of payments and total revenue for each group, helping management compare categories and make more informed decisions about inventory and promotions.

For revenue, I'm using the actual payment amount and attributing it to the month in which the associated rental occurred, rather than the date the payment was received."

**Execute:** Nothing yet. This is your introduction.

**Show:** Briefly display the report title or the SQL script header and explain the business question.

**Transition:** "Before I walk through the SQL for requirements B through F, I'll set up a separate reporting schema."

---

## Card 2 | Setup: Reporting schema

**Talking points**

"For the initial setup, I'm using a separate schema called pa_practice. All of the original DVD rental data remains in the public schema, while the objects I'm creating for this assessment are organized separately.

CREATE SCHEMA IF NOT EXISTS creates the schema only if it isn't already present. This lets me rerun the setup without deleting existing objects. My extraction queries read from public, and my reporting operations write to pa_practice, so the original source records remain unchanged."

**Execute:**
- Block 01: Create the reporting schema.

**Show:** Successful execution, or a notice that the schema already exists.

**Transition:** "With that setup complete, I can move on to the first SQL requirement."

---

## Card 3 | Part B: User-defined transformation function

**Talking points**

"For requirement B, I need to perform a custom data transformation using a user-defined function. The transformation I chose is converting the rental timestamp into a reporting month. To do that, I created a function called format_rental_month. It accepts one input parameter, input_date, which has a TIMESTAMP data type, and returns TEXT.

I'm using PostgreSQL's TO_CHAR function to format the original rental timestamp as YYYY-MM. Including both the year and month prevents transactions from the same month in different years from being grouped together. This makes the month value easier to interpret and consistent throughout the report.

The function is written in PL/pgSQL. The RETURN statement supplies the transformed value to whatever query calls the function. I'm retaining the original rental timestamp in the detailed report as well, so we don't lose the transaction-level date and time."

**Execute:**
- Block 02: Create the function. Select the entire definition through `$$;`.
- Block 03: Test the function against ten existing rental records.

**Show:** Successful creation followed by ten rows containing the original `rental_date` and transformed `rental_month`. Point to one example, such as `2005-06`.

**Explain the result:** "This confirms the function returns the correct year and month without modifying the original timestamp."

**Transition:** "Now that the function is working, I can use that formatted month value in both sections of my report."

---

## Card 4 | Part C: Reporting tables

**Talking points**

"Moving on to requirement C, these two CREATE TABLE statements define the detailed and summary sections of the business report I introduced earlier. The first table, rental_detail, contains eight fields and represents one payment per row. I'm using payment_id as the primary key to make each payment unique. The rental ID, film title, category, and dates provide the context needed to trace an individual transaction.

The second table, rental_summary, contains four fields: the rental month, category name, total payment count, and total revenue. Its composite primary key consists of rental_month and category_name. Those two fields together uniquely identify each summary group, because the same category can appear in multiple months and a month can contain multiple categories.

For the data types, I'm using INTEGER for identifiers and payment counts, TIMESTAMP to preserve the original date and time, and TEXT or VARCHAR for the formatted month and descriptive names.

The rate and payment amount use NUMERIC with two decimal places to maintain exact monetary precision. The summary's NUMERIC(12,2) provides additional capacity for accumulated revenue. I also set the summary payment count and revenue to default to zero, and use NOT NULL constraints on the summary fields."

**Execute:**
- Block 04: Create both tables. Highlight both CREATE TABLE statements.
- Block 05: Query information_schema.tables to verify table existence.

**Show:** Both reporting tables, `rental_detail` and `rental_summary`, listed in `pa_practice`. Point out the field definitions, data types, and primary keys in Block 04 itself; Block 05 verifies existence only.

**Explain the result:** "Both tables are now available to hold the report sections. The primary key on the summary table will also be important when I create the trigger."

**Transition:** "With the reporting tables defined, the next step is to retrieve the information that will populate them."

---

## Card 5 | Part D: Source data extraction

**Talking points**

"For requirement D, I wrote a SELECT query to extract the raw data needed for my detailed report. I'm starting with the payment table because the actual amount paid is the basis for the report's revenue calculation. I need information from six source tables to associate the payment with a particular rental, film, and category.

The payment table joins to rental using rental_id. Rental joins to inventory using inventory_id, and inventory joins to film using film_id. Film_category connects each film to its category, and I join to category using category_id to retrieve the category name.

I'm using INNER JOIN because I'm retrieving records with matching relationships across these tables. The aliases p, r, i, f, fc, and c correspond to the table names and make it easier to reference their columns throughout the query.

In the SELECT statement, I call the function created in Part B to generate rental_month. I also use column aliases such as film_title, category_name, and payment_amount so the extracted fields match the detailed table. The standard rental rate is included for context, but the actual payment amount is what I'll aggregate as revenue.

The query orders the output by payment_id. At this stage it's only a SELECT statement, so it retrieves the data without inserting it into the reporting table."

**Execute:**
- Block 06: Run the extraction query.

**Show:** The eight extracted columns, including film title, category, original rental date, transformed rental month, and actual payment amount. The previously validated dataset contains 14,596 extracted payments. If pgAdmin limits displayed rows, do not assume the displayed subset is the full count.

**Explain the result:** "The extraction produces the fields needed by the detailed report. This same extraction logic will be reused when I build the stored procedure."

**Transition:** "At this point, I have the report structure and the extraction logic. I still need a way to keep the summary up to date whenever new detail records are inserted."

---

## Card 6 | Part E: Create the trigger

**Talking points**

"Requirement E addresses that by asking for a trigger on the detailed table that automatically updates the summary as new data is added. There are two parts to my implementation. First, I create the trigger function, update_rental_summary, and then I attach the trigger to the detailed table. Unlike the transformation function from requirement B, this function returns the TRIGGER data type because it will execute in response to a database event.

NEW gives the function access to the values from the detail record being inserted. I'm using NEW.rental_month, NEW.category_name, and NEW.payment_amount to populate the summary. For a new month-category combination, the function inserts a summary record with a payment count of one and the amount from that payment.

If the month and category already exist, the ON CONFLICT clause uses the summary table's composite primary key to identify the existing row. Instead of inserting a duplicate, DO UPDATE increments total_payments by one and adds EXCLUDED.total_revenue to the existing total. EXCLUDED represents the values that were proposed for the new summary record.

The trigger is attached to rental_detail and is configured as AFTER INSERT FOR EACH ROW. This means it fires once for every inserted detail record, including when multiple rows are inserted in a single statement. The DROP TRIGGER IF EXISTS statement lets me replace an existing trigger before recreating it."

**Execute:**
- Block 07: Create the trigger function. Select the entire definition through `$$;`.
- Block 08: Drop any existing trigger and create the AFTER INSERT trigger. Highlight both statements.

**Show:** Successful execution of both blocks. A notice that a trigger does not yet exist on the first run is normal.

**Transition:** "Now that the trigger is active, I'll insert a single payment to demonstrate that the summary table updates automatically."

---

## Card 7 | Part E: Demonstrate the trigger

**Talking points**

"Still working within requirement E, I want to demonstrate that the trigger works before loading the full report. To isolate its behavior, I'll insert a single payment and check what happens in both reporting tables. I'll first truncate both reporting tables to remove any existing reporting data. This affects only the tables in pa_practice, not the original source data.

The next query uses the extraction logic from Part D, but adds ORDER BY payment_id and LIMIT 1 to select one payment. I'm inserting that record into rental_detail only. There is no separate INSERT into rental_summary in this test."

**Execute and explain each result before moving to the next block:**

| Block | Execute | Show and explain |
|---|---|---|
| 09 | Truncate both reporting tables. | Successful truncate. Both report tables have been cleared. |
| 10 | Insert one payment using the INSERT INTO ... SELECT query. | One detail record inserted. This is the actual single-payment insert. The trigger fires automatically. |
| 11 | SELECT from rental_detail. | Payment 17503; Rules Human; Horror; 2005-06; $7.99. |
| 12 | SELECT from rental_summary. | 2005-06; Horror; total_payments = 1; total_revenue = $7.99. |
| 13 | Compare physical row counts and revenue totals. | Detail count = 1; summary count = 1; both revenue totals = $7.99. |

**Explain the result:** "As we can see, the summary row appeared even though I only inserted into the detailed table. Both row counts and revenue amounts match. This demonstrates the trigger's initial insert behavior. When I load all the data in the next section, the trigger will also exercise the ON CONFLICT update path as additional payments belong to existing groups."

**Transition:** "That completes the trigger demonstration for requirement E. I can now use this trigger to rebuild the full report without manually inserting summary records."

---

## Card 8 | Part F: Stored procedure and full refresh

**Talking points**

"For requirement F, I wrote a stored procedure that refreshes the data in both reporting tables using the extraction query from requirement D. The procedure is called refresh_rental_report. Unlike the functions, it is defined using CREATE OR REPLACE PROCEDURE and is executed using CALL.

The first operation inside the procedure truncates both the detailed and summary tables. Clearing both is important because the trigger adds to existing summary values. If previous totals were left in place, the new payments could increase those totals incorrectly.

Next, INSERT INTO specifies the eight target columns in the detailed table, and the SELECT retrieves the corresponding fields from the same six source tables used in Part D. This time I don't limit the query to one payment, so it reloads the full historical dataset.

The existing AFTER INSERT trigger remains active. As each detailed record is inserted, it automatically creates or updates the corresponding monthly category group in the summary table. That means I don't need a separate manual aggregation statement in the procedure.

The procedure includes a comment documenting the intended refresh schedule. That comment does not execute or schedule anything by itself."

**Execute:**
- Block 14: Create the stored procedure. Select the entire definition through `$$;`.
- Block 15: Execute `CALL pa_practice.refresh_rental_report();` separately.

**Show:** Successful procedure creation, followed by successful CALL execution. Creating the procedure alone does not refresh the report.

**Transition:** "The procedure has now rebuilt both reporting tables. To complete the demonstration of requirement F, I'll switch to my validation script and verify the results."

---

## Card 9 | Post-Part F: Validate the full report

**Switch to `07_validation.sql` in your second Query Tool window.** Execute one named validation query at a time. Do not rerun Blocks 09–13 before these checks, because that would replace the full report with the single-payment test.

### Validation 1: Row counts

**Talking points**

"The first thing I want to verify after the refresh is that both reporting tables contain data. COUNT(*) returns the number of physical rows in each table. I expect the summary to have fewer rows because it aggregates individual payments into month-category groups."

**Execute:** Validation 1 in `07_validation.sql`.

**Show:** 14,596 detailed records and 64 summary records.

**Transition:** "Even though the row counts are different, the number of payments represented by each table should match."

### Validation 2: Payment counts and revenue

**Talking points**

"For the second validation, I'm comparing the actual number of payments represented by each table, as well as revenue. I'm using COUNT(*) on the detailed table because each row represents a payment. In the summary table, each row can represent multiple payments, so I'm using SUM(total_payments) instead of counting the summary rows.

I'm also comparing the sum of payment_amount in the detailed table with the sum of total_revenue in the summary table. These values should match if the trigger has aggregated the payments correctly."

**Execute:** Validation 2.

**Show:** 14,596 payments on both sides and $61,312.04 of revenue in both tables.

**Transition:** "The overall totals match, but I also want to confirm that the individual monthly category groups match."

### Validation 3: Group-level comparison

**Talking points**

"For the third validation, I want to go beyond the overall totals and compare the month-category groups individually. This query joins the detailed and summary tables by rental month and category. GROUP BY lets me independently calculate the payment count and revenue for each matching group.

HAVING filters the aggregated results so the query only returns groups where the calculated count or revenue differs from the stored summary value."

**Execute:** Validation 3.

**Show:** Zero rows. This is the expected result, not an error.

**Transition:** "The matched groups reconcile correctly. I'll now display the highest-revenue groups to connect the results back to my business question."

### Validation 4: Business report results

**Talking points**

"The fourth query gives me an example of how the completed report can be used to answer the business question from requirement A. It reads from the summary table and orders the month-category combinations by total_revenue in descending order. LIMIT 10 returns the ten highest-revenue combinations across the entire dataset.

This is an example of how management can use the summary without reviewing all individual transactions. They can compare revenue across categories and reporting months and identify areas for further investigation."

**Execute:** Validation 4.

**Show:** Ten ranked month-category records. Point out a visible month, category, and revenue value.

**Transition:** "I'll finish with a more comprehensive reconciliation that also checks for missing or unexpected summary groups."

### Validation 5: Comprehensive reconciliation

**Talking points**

"For the final validation, I want to make sure no month-category groups are missing from either side of the reconciliation. The common table expression, or CTE, independently aggregates the detailed table by rental month and category using COUNT and SUM.

Unlike Validation 3, which uses an INNER JOIN, this query uses a FULL OUTER JOIN. That lets me identify groups that exist on one side but are missing from the other, in addition to groups with incorrect values.

COALESCE returns the available month and category key, even if the group is missing from one table. IS DISTINCT FROM compares the calculated and stored values and handles NULL differences, so the query can detect missing groups as well as mismatched payment counts and revenue."

**Execute:** Validation 5. Highlight the complete WITH statement through its final semicolon.

**Show:** Zero rows.

**Explain the result:** "The report contains 14,596 payments and $61,312.04 in revenue, and the group-level reconciliation found no discrepancies. This confirms the summary accurately reflects the detailed reporting table."

The five checks reconcile the reporting tables to each other. The separate source-extraction checks completed during rehearsal established agreement with the original source payments.

**Transition:** "That completes the full-report validation. The last requirement related to the SQL solution is how I would automate the refresh." If demonstrating repeatability, go to Card 10 first and use its transition instead of this one; otherwise continue directly to Card 11.

---

## Card 10 | Optional: Repeat the refresh

**Talking points**

"Since the procedure clears both reporting tables before reloading them, running it again against unchanged source data should produce the same results instead of accumulating duplicate records or revenue."

**Execute:**
- Return to Block 15 in `08_panopto_demonstration.sql` and CALL the procedure again.
- Return to `07_validation.sql` and repeat Validations 1 and 2.

**Show:** The same 14,596 detail records, 64 summary groups, 14,596 total payments, and $61,312.04 on both sides.

**Transition:** "The repeated refresh produces consistent results. I'll finish by explaining how I would automate it."

---

## Card 11 | Part F1: Job scheduling and reporting frequency

**Talking points**

"Finally, for requirement F1, I need to identify a job scheduling tool that could automate the stored procedure from requirement F. I would use pgAgent where it is available. I'd configure an enabled SQL job step targeting the dvdrental database, with the command CALL pa_practice.refresh_rental_report().

I would schedule it for 2 AM on the first day of each month, in the business's local time zone. This would provide 12 scheduled refreshes each year, supporting monthly management reviews and running outside normal business hours. Because the procedure reloads historical data, it also incorporates changes to earlier records.

I would verify that the scheduling service is running, the database account has the necessary permissions, the time zone is correct, and execution history is checked for failures. This is my proposed scheduling approach; I did not deploy or test the scheduled job in the WGU lab."

For a new production deployment, note that pgAgent has been deprecated and supported alternatives should be evaluated.

**Execute:** No new SQL. Optionally return to Block 15 to point out the exact CALL command that the job would execute. Do not run it again unless intentionally repeating the refresh.

**Show:** The CALL command and the schedule comment in Block 14, if helpful.

**Transition:** "That covers the scheduling approach and completes the technical requirements for this report."

---

## Close the recording

"To summarize, I began with a business question and demonstrated how each SQL component contributes to the report, from the initial transformation and extraction through the automated summary updates and full refresh. The validation confirms that the detailed and summary data reconcile. This gives management the monthly category revenue information needed to compare film categories and investigate changes in performance."

**Execute:** Nothing further.

**Show:** Your final validation results, then stop recording. Review the processed recording for clear narration, webcam visibility, SQL execution, and results before submitting its Panopto URL with your written assessment.
