# D326 assessment explanation and rehearsal guide

**Source:** `PA_Written_Report_Updated.docx` (latest supplied submission draft). All six SQL blocks below are copied directly from its SQL Code paragraphs, in report order, without edits. The explanatory notes are study guidance, not submission text.

## How to rehearse

For Part A, explain the business rationale in your own words. For the technical sections, read a block, then look away and explain its purpose, inputs, important statements, and expected result in your own words. Use the talking points as prompts and the example conversational explanations as rehearsal references, not a script to memorize. During the recording, point to the relevant lines instead of reading every keyword aloud. Keep your face visible on camera.

The report attributes revenue to rental month, counts payment transactions, and sums actual payment amounts. Part F execution and full validation are pending in the source document. This guide deliberately excludes extra test SQL that is not in the submitted report. For execution order, create the schema from Part C before creating the Part B function if the schema does not already exist; the blocks below retain the report's order.

## A. Real-world business report

**Business question:** Which film categories generate the highest total rental revenue each month, and how does revenue performance vary across categories over time?

**Understand the design:** Management needs a way to compare categories and identify trends to inform inventory purchases and promotions. The report measures actual payments associated with rentals in each rental month, not profit or cash receipts by payment month.

**Talking points:** Start with the business problem rather than PostgreSQL. Explain who uses the report, what they want to learn, and why you chose two levels of detail. Mention that revenue is attributed to rental month.

**Example conversational explanation:**

The business question I'm trying to answer is which film categories generate the most rental revenue each month and how that performance changes over time. This matters because management can use those trends to make decisions about inventory and promotions. I created two reporting tables because managers need a high-level comparison, while analysts need the individual transactions behind those numbers. One important distinction is that I'm assigning each payment to the month of its associated rental, not the month the payment was received.

**Check your understanding**

**Q: What decision could management make using this report?**

**Answer:** Management could compare monthly category revenue and use the results to prioritize inventory purchases or promotions. The report identifies performance patterns, not guaranteed outcomes.

**Q: Why is revenue not necessarily profit?**

**Answer:** Revenue is the sum of actual payment amounts. Profit requires subtracting costs and expenses, which our report does not capture.

## A1. Specific report fields

**Understand the design:** The detail table has one row per extracted payment, while the summary has one row per rental month and category.

| Detail field | What to explain |
|---|---|
| `payment_id` | Identifies the individual payment and serves as the primary key. |
| `rental_id` | Connects the payment to its rental. |
| `rental_date` | Preserves the original date and time for investigation. |
| `rental_month` | Provides the consistent monthly grouping key. |
| `film_title` | Identifies which film contributed to revenue. |
| `category_name` | Identifies the category used for comparisons. |
| `rental_rate` | Provides the standard film rental rate for context. |
| `payment_amount` | Provides the actual amount used in revenue calculations. |

| Summary field | What to explain |
|---|---|
| `rental_month` | Identifies the reporting period. |
| `category_name` | Identifies the category within that period. |
| `total_payments` | Counts payment transactions in the group, not distinct rentals. |
| `total_revenue` | Sums actual payment amounts in the group. |

**Talking points:** Contrast the individual payment with the monthly category total. Explain why both rental rate and payment amount are useful but only the latter is summed.

**Example conversational explanation:**

The detailed table represents individual payment transactions. I use payment_id to identify each payment and rental_id to link it back to the rental. I retain the original rental date, the formatted month, the film title and its category so I can investigate where the revenue came from. The rental rate tells me the standard price, while payment_amount tells me what was actually paid. In the summary table, I group by rental month and category, count the payments, and add their actual amounts. That gives management a much smaller set of records to review.

**Check your understanding**

**Q: Could two payments relate to the same rental?**

**Answer:** Yes. A rental can have multiple associated payments, so rental_id is not necessarily unique in the extracted data. I use payment_id as the detail primary key because the report measures individual payments.

**Q: What makes a summary row unique?**

**Answer:** The combination of rental_month and category_name is unique. Part C enforces this with a composite primary key, allowing one summary row per category per month.

## A2. Data types

| Fields | Type | Reason |
|---|---|---|
| `payment_id`, `rental_id`, `total_payments` | INTEGER | Whole-number identifiers or counts. |
| `rental_date` | TIMESTAMP | Retains date and time. |
| `rental_month` (both tables) | TEXT | Stores the formatted YYYY-MM key. |
| `film_title` | VARCHAR(255) | Variable-length film titles. |
| `category_name` (both tables) | VARCHAR(25) | Variable-length category names. |
| `rental_rate` | NUMERIC(4,2) | Exact decimal rate, up to four digits total, two after the decimal. |
| `payment_amount` | NUMERIC(5,2) | Exact decimal payment amount. |
| `total_revenue` | NUMERIC(12,2) | Larger precision for accumulated monetary totals. |

**Talking points:** Group the types by purpose instead of reading every field aloud. Explain why exact decimal arithmetic matters for money and why aggregated revenue needs more capacity. Point out that the composite primary key prevents duplicate month/category groups.

**Example conversational explanation:**

I chose the data types based on what each field represents. Identifiers and payment counts are integers because they are whole numbers. The rental date is a timestamp because I want to preserve the original date and time, while the formatted month is text. Film titles and category names use VARCHAR because their lengths vary. For monetary values, I use NUMERIC with two decimal places to preserve decimal precision. The summary revenue field has a larger precision because it accumulates many payments. I also use a composite primary key on month and category so there can only be one summary record for each combination.

**Check your understanding**

**Q: What does the 2 in NUMERIC(12,2) mean?**

**Answer:** It is the scale, or number of digits after the decimal point. The precision is 12 total digits, leaving up to 10 digits before the decimal. This provides exact decimal storage for aggregated monetary amounts.

**Q: Why keep both TIMESTAMP and TEXT?**

**Answer:** The TIMESTAMP preserves the original rental date and time for transaction-level investigation. The TEXT field stores the YYYY-MM value returned by our function for monthly grouping. Part C defines both fields.

## A3. Source tables and rationale

| Source | Relevant fields | Role |
|---|---|---|
| `public.payment` | payment_id, rental_id, amount | Starting point for actual revenue. |
| `public.rental` | rental_id, rental_date, inventory_id | Supplies the rental date and inventory reference. |
| `public.inventory` | inventory_id, film_id | Connects a rented copy to its film. |
| `public.film` | film_id, title, rental_rate | Supplies title and standard rate. |
| `public.film_category` | film_id, category_id | Connects films to categories. |
| `public.category` | category_id, name | Supplies readable category names. |

**Understand the design:** Follow the relationship chain: payment → rental → inventory → film → film_category → category. The reporting objects reside in `pa_practice`; the original tables reside in `public`. The extraction reads source data and writes only to the reporting tables. This is logical organization, not physical or permission isolation. Appropriate privileges would be needed to enforce read-only source access.

**Talking points:** Explain why payment alone cannot answer the business question. Walk through the relationship chain using the identifiers. Describe the schema as a separate folder within the same database, then connect that choice to safely rebuilding the report in Part F.

**Example conversational explanation:**

The payment table gives me the amount paid, but it doesn't tell me the film category or rental month by itself. I join payment to rental using rental_id, then rental to inventory using inventory_id. Inventory gives me the film_id, which lets me retrieve the title and rental rate from film. I then use film_category to connect the film to category and retrieve its name. I keep my reporting objects in pa_practice, which is like a separate folder within the same database. My extraction reads the public tables, and my refresh writes to the reporting tables only. The schema provides logical organization; it does not by itself enforce read-only permissions.

**Check your understanding**

**Q: Why is inventory needed between rental and film?**

**Answer:** The rental identifies the physical inventory copy using inventory_id, rather than identifying the film directly. The inventory table supplies film_id, which connects us to the film title and rate.

**Q: Why is film_category needed?**

**Answer:** It is the mapping table connecting film_id to category_id. Joining it to category lets us retrieve the readable category name needed for the report.

**Q: What would happen if one payment mapped to multiple categories?**

**Answer:** The joins could return multiple rows with the same payment_id. Since Part C makes payment_id the primary key, the load would fail with a duplicate-key error rather than silently store duplicate payments. Our design assumes one category per extracted payment, which still needs full dataset validation. A multi-category dataset would require a revised reporting grain and revenue allocation rule.

## A4. Custom data transformation

**Understand the design:** The source rental timestamp includes the day and time. The function `format_rental_month` uses `TO_CHAR` to produce YYYY-MM text. For example, `2005-06-15 23:57:20` becomes `2005-06`. Keeping the year prevents June of different years from being combined. The original timestamp remains available in the detail table.

**Talking points:** Explain the business need for monthly grouping first, then describe the transformation and why the original timestamp is retained. Connect to Part B.

**Example conversational explanation:**

The original rental date contains the exact day and time, but my business question is about monthly performance. I need a consistent value that groups rentals from the same month together. My function converts the timestamp into YYYY-MM, so June 15, 2005 becomes 2005-06. Including the year prevents June from different years being grouped together. I still keep the original timestamp in the detail table because an analyst might need to investigate a specific transaction. I'll demonstrate the function in Part B.

**Check your understanding**

**Q: Why not group by the full timestamp or by month name alone?**

**Answer:** The full timestamp is too granular for monthly reporting. A month name alone would combine the same month across different years. YYYY-MM gives us a consistent year-and-month grouping key.

**Q: Does the function change the original source record?**

**Answer:** No. TO_CHAR returns a formatted text value. Our SELECT reads the source timestamp and the result is stored separately in rental_month when we load the reporting table.

## A5. Business uses of detailed and summary tables

**Understand the design:** Managers use the summary to compare revenue by category and month. Analysts use the detail to investigate the payments and films behind those totals. For example, if Horror revenue changes in June 2005, the summary reveals the change and the detail lets an analyst examine contributing films and payments.

**Talking points:** Start with a management question, then explain how an analyst could investigate the result. Distinguish payment count from unique rental count. Connect to Part E, which keeps the summary updated on detail inserts.

**Example conversational explanation:**

If management wants to know which category earned the most revenue in a particular month, they can start with rental_summary. If they notice a change in Horror revenue, for example, an analyst can go to rental_detail and examine the films and individual payments contributing to that total. The payment count represents transactions, not necessarily unique rentals. The two tables work together: one answers the high-level business question and the other helps explain the result. My trigger maintains those summary totals whenever new detail rows are inserted.

**Check your understanding**

**Q: Which table would you use to compare categories?**

**Answer:** I would use rental_summary because it already contains total revenue and payment counts grouped by month and category.

**Q: Which would you use to reconcile a particular payment?**

**Answer:** I would use rental_detail because it retains payment_id, rental_id, the original rental timestamp and actual payment amount.

**Q: Can the report alone establish why revenue changed?**

**Answer:** No. It can show where revenue changed and which payments or films contributed. Establishing the cause may require additional information, such as promotions, inventory availability or customer behavior.

## A6. Report refresh frequency

**Understand the design:** The proposed schedule is the first day of every month at 2:00 AM in the business's local time zone, totaling 12 scheduled refreshes per year. The procedure rebuilds the full historical report, including available preceding-month data and changes to older records. On-demand refreshes are also possible.

**Talking points:** Explain why monthly reporting fits the business question and why an overnight schedule is intended to reduce disruption. Distinguish the procedure that rebuilds the report from the trigger that updates the summary on insertion and pgAgent that would schedule the procedure. The schedule is proposed, not deployed or verified.

**Example conversational explanation:**

Because management is reviewing monthly performance, I propose refreshing the report once a month, on the first day at 2 AM local business time. That gives us 12 scheduled refreshes per year, and the overnight timing is intended to reduce disruption. The stored procedure rebuilds the reporting tables from the current source data, and the trigger updates the summary as the detail rows are inserted. I would use pgAgent to schedule the procedure. The schedule is a proposed implementation, not an active job I've configured in the lab.

**Check your understanding**

**Q: Does the procedure load only last month’s data?**

**Answer:** No. Part F clears both reporting tables and reloads all matching historical source records. There is no date filter. The monthly schedule controls when the refresh happens, not which months are loaded.

**Q: Does creating a procedure automatically schedule it?**

**Answer:** No. CREATE PROCEDURE defines the operation. CALL executes it, and pgAgent would be configured separately in Part F1 to run that call on the proposed schedule.

### Transition into the technical demonstration

Use the business requirements as your bridge: you have identified the data, the monthly transformation, the two reporting tables, and the refresh strategy. Now show how those decisions are implemented in SQL. If starting from an empty database schema, create `pa_practice` before the Part B function; the guide below retains the written report's section order.

## B. User-defined function

```sql
CREATE OR REPLACE FUNCTION pa_practice.format_rental_month(input_date TIMESTAMP)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN TO_CHAR(input_date, 'YYYY-MM');
END;
$$;
```

**Purpose:** Turn a rental timestamp into a consistent monthly grouping key while preserving the original date in the detail table.

**Understand the code**
- `CREATE OR REPLACE FUNCTION` defines a reusable function or replaces its existing definition.
- `input_date TIMESTAMP` is the named input parameter; `RETURNS TEXT` declares the output type.
- `LANGUAGE plpgsql` selects PostgreSQL's procedural language. `AS $$` and the closing `$$` delimit the function body; `BEGIN` and `END` enclose its statements.
- `RETURN TO_CHAR(input_date, 'YYYY-MM')` formats the timestamp and returns a year-month string. Including the year prevents different years' June rentals from being grouped together.

**Talking points:** Start with why individual timestamps are too granular. Point to the input and return types, then explain the format. Use June 15, 2005 as an example: the result is `2005-06`. The function does not change the source date.

**Example conversational explanation:**

Here I'm creating a function called format_rental_month. It accepts a timestamp called input_date and returns text. LANGUAGE plpgsql tells PostgreSQL which language the function body uses. Inside BEGIN and END, I use RETURN with TO_CHAR to format the input as YYYY-MM. For example, a rental on June 15, 2005 returns 2005-06. This gives me the monthly grouping value I need without changing the original timestamp. CREATE OR REPLACE lets me define or replace the function, and the dollar signs delimit its body.

**Check your understanding**

**Q: Why not group by the original timestamp?**

**Answer:** The original timestamp includes the day and time, so grouping by it would produce much finer groups than the monthly report requires. The function returns a consistent YYYY-MM key.

**Q: Why include the year?**

**Answer:** Including the year keeps the same calendar month in different years separate, such as 2005-06 and 2006-06.

**Q: Does creating the function transform every row?**

**Answer:** No. Creating the function only defines reusable logic. The transformation happens when the function is called for a timestamp, such as in the Part D SELECT or Part F load.

## C. Detailed and summary tables

```sql
CREATE SCHEMA IF NOT EXISTS pa_practice;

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

CREATE TABLE IF NOT EXISTS pa_practice.rental_summary (
    rental_month TEXT NOT NULL,
    category_name VARCHAR(25) NOT NULL,
    total_payments INTEGER NOT NULL DEFAULT 0,
    total_revenue NUMERIC(12,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (rental_month, category_name)
);
```

**Purpose:** Establish the reporting schema and two tables at different levels of detail.

**Understand the code**
- `CREATE SCHEMA IF NOT EXISTS` creates a logical namespace if absent. The `pa_practice.` prefix explicitly identifies the destination schema.
- `CREATE TABLE IF NOT EXISTS` creates the table if absent; it does not reconcile an existing table's definition.
- `payment_id INTEGER PRIMARY KEY` uniquely identifies each detail payment and prevents duplicate or null identifiers. The design assumes each extracted payment maps to one category.
- `TIMESTAMP` retains date and time; `TEXT` stores the transformed month; `VARCHAR(255)` and `VARCHAR(25)` limit title and category lengths.
- `NUMERIC(4,2)` and `NUMERIC(5,2)` store exact decimal amounts with two fractional digits; the first number is total precision.
- In the summary, `NOT NULL` requires values, and `DEFAULT 0` supplies zero when a value is omitted. `NUMERIC(12,2)` allows larger aggregated amounts.
- `PRIMARY KEY (rental_month, category_name)` is a composite key: the combination must be unique, not either field individually.

**Talking points:** Explain the difference between one payment and one month/category group. Point out the two primary keys and why the summary needs a larger monetary type. Explain that only the reporting schema is being created or populated, not the original source tables. Schema separation is logical, not a permissions boundary.

**Example conversational explanation:**

Here I'm defining the two reporting tables in pa_practice. In rental_detail, payment_id is the primary key because each row represents a payment, not necessarily a unique rental. In rental_summary, I use rental_month and category_name together as a composite primary key because neither field is unique on its own. The count and revenue fields are NOT NULL and default to zero if omitted. I use a larger NUMERIC precision for total_revenue because it stores accumulated payments. These definitions create reporting objects rather than modifying the original public tables. The separate schema is logical organization, not a security boundary.

**Check your understanding**

**Q: Can two categories share a month?**

**Answer:** Yes. For example, Horror and Comedy can both have a row for 2005-06 because their category names differ.

**Q: Can the same category appear in multiple months?**

**Answer:** Yes. Horror can appear in 2005-06 and 2005-07. The composite primary key requires only the combination to be unique.

**Q: Does creating the tables load records?**

**Answer:** No. CREATE TABLE defines the structure and constraints. Records are loaded later using INSERT, including the full refresh in Part F.

## D. Raw data extraction

```sql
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
INNER JOIN public.rental AS r ON p.rental_id = r.rental_id
INNER JOIN public.inventory AS i ON r.inventory_id = i.inventory_id
INNER JOIN public.film AS f ON i.film_id = f.film_id
INNER JOIN public.film_category AS fc ON f.film_id = fc.film_id
INNER JOIN public.category AS c ON fc.category_id = c.category_id
ORDER BY p.payment_id;
```

**Purpose:** Assemble the eight detail fields from six original tables in a single result set.

**Understand the code**
- `SELECT` lists the output columns in detail-table order. Prefixes such as `p.` identify the source alias.
- `AS` assigns aliases to tables or output columns. For example, `p.amount AS payment_amount` names the result column without renaming the source field.
- `FROM public.payment AS p` starts with payment transactions, which define the intended grain of the report.
- Each `INNER JOIN ... ON` retains matching records according to the specified relationship:
  - Payment → rental: `rental_id` identifies the associated rental.
  - Rental → inventory: `inventory_id` identifies the rented copy.
  - Inventory → film: `film_id` identifies the movie.
  - Film → film_category: `film_id` connects the movie to its category mapping.
  - Film_category → category: `category_id` retrieves the category name.
- The function call creates the month field from `r.rental_date`; the original timestamp is also selected.
- `ORDER BY p.payment_id` sorts the result by payment identifier. It does not guarantee storage order in a table.

**Talking points:** Trace one payment through the joins rather than reading every line. Explain why the category name requires the mapping table. Distinguish standard rental rate from actual payment amount: revenue uses the latter. This query only reads source data; it does not insert anything.

**Example conversational explanation:**

This query extracts the information I need from the six source tables. I start with payment, which I alias as p, because the report measures actual payments. Each INNER JOIN follows a matching identifier through rental, inventory, film, film_category and category. That gives me the rental timestamp, film title, standard rental rate and category name associated with each payment. I call my function on r.rental_date to produce rental_month, and I use aliases to give the output fields meaningful names. The actual payment amount is what contributes to revenue, not the standard rental rate. ORDER BY sorts the query results by payment ID. At this stage I'm only retrieving data, not inserting it.

**Check your understanding**

**Q: What happens if a join has no match?**

**Answer:** An INNER JOIN excludes that row from the result. Because the extraction uses inner joins throughout, a payment must have a matching relationship along the entire join chain to appear in the report.

**Q: What if a film maps to multiple categories?**

**Answer:** The extraction can return the same payment more than once, once per matching category. The detail primary key would reject duplicate payment IDs during insertion. Full validation is needed to confirm the assumption and to check that intended source payments are not lost through unmatched joins.

## E. Summary maintenance trigger

```sql
CREATE OR REPLACE FUNCTION pa_practice.update_rental_summary()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO pa_practice.rental_summary (
        rental_month, category_name, total_payments, total_revenue
    )
    VALUES (NEW.rental_month, NEW.category_name, 1, NEW.payment_amount)
    ON CONFLICT (rental_month, category_name)
    DO UPDATE SET
        total_payments = rental_summary.total_payments + 1,
        total_revenue = rental_summary.total_revenue + EXCLUDED.total_revenue;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_update_rental_summary ON pa_practice.rental_detail;
CREATE TRIGGER trg_update_rental_summary
AFTER INSERT ON pa_practice.rental_detail
FOR EACH ROW
EXECUTE FUNCTION pa_practice.update_rental_summary();
```

**Purpose:** Automatically maintain monthly category totals whenever a detail row is inserted.

**Understand the code**
- The function returns `TRIGGER`, meaning it is intended for invocation by a trigger rather than an ordinary scalar function.
- `INSERT INTO ... (columns)` identifies the destination columns. `VALUES` supplies the month, category, count of one and actual payment amount from `NEW`, the newly inserted detail row.
- `ON CONFLICT (rental_month, category_name)` uses the summary's composite key to detect an existing group.
- `DO UPDATE SET` increments the existing count and adds the incoming amount. `rental_summary.total_revenue` is the existing total; `EXCLUDED.total_revenue` is the proposed insert value, not the previous total.
- `RETURN NEW` returns the new row from the trigger function; an AFTER trigger ignores the return value.
- `DROP TRIGGER IF EXISTS` removes the previous trigger definition if present, allowing recreation without a duplicate-name error.
- `CREATE TRIGGER` attaches the function to `rental_detail`. `AFTER INSERT` specifies the event and timing; `FOR EACH ROW` means one invocation per inserted row; `EXECUTE FUNCTION` identifies the function to run.

**Talking points:** Explain the two paths: first payment for a month/category creates a group; subsequent payments update it. For a hypothetical second payment of $2.00 after $7.99, the total would be $9.99 and the count two. Explain that defining the trigger does not itself insert data.

**Example conversational explanation:**

There are two pieces here: the trigger function and the trigger that calls it. When a detail row is inserted, NEW gives the function access to that row. I attempt to insert its month and category into the summary with a count of one and its payment amount. If that combination already exists, ON CONFLICT updates the existing row instead. I add one to the current count and add EXCLUDED.total_revenue, which is the amount from the proposed insert. For example, if the existing total is $7.99 and another payment of $2.00 arrives for the same group, the total becomes $9.99 and the count becomes two. That's a hypothetical example. The AFTER INSERT trigger runs once for each inserted detail row; creating it alone does not populate the summary. It does not handle updates or deletes.

**Observed result from the report:** Payment 17503, Rules Human, Horror, 2005-06; one row in each reporting table and $7.99 in both. This demonstrates the new-group path. The existing-group path and full aggregation remain pending validation in the report.

**Check your understanding**

**Q: Why is ON CONFLICT necessary?**

**Answer:** The summary composite key permits only one row per month and category. ON CONFLICT lets the trigger update that existing row instead of attempting a duplicate insert. It increments the existing payment count by one and adds the incoming payment amount using EXCLUDED.total_revenue.

**Q: Why count payments rather than distinct rentals?**

**Answer:** The detail table represents payment transactions, and the trigger runs once per inserted payment row. Multiple payments may belong to the same rental, so this count measures payments, not unique rentals.

**Q: Does the trigger handle updates or deletes?**

**Answer:** No. It is an AFTER INSERT trigger only. Updates or deletes to existing detail rows would not automatically adjust the summary. Our full refresh clears both tables and rebuilds them from current source data.

## F. Stored refresh procedure

```sql
-- Schedule: once per month, first day at 2:00 AM local business time.
-- 12 scheduled executions per year; additional on-demand runs as needed.
CREATE OR REPLACE PROCEDURE pa_practice.refresh_rental_report()
LANGUAGE plpgsql
AS $$
BEGIN
    TRUNCATE TABLE pa_practice.rental_detail, pa_practice.rental_summary;

    INSERT INTO pa_practice.rental_detail (
        payment_id, rental_id, rental_date, rental_month,
        film_title, category_name, rental_rate, payment_amount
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
    INNER JOIN public.rental AS r ON p.rental_id = r.rental_id
    INNER JOIN public.inventory AS i ON r.inventory_id = i.inventory_id
    INNER JOIN public.film AS f ON i.film_id = f.film_id
    INNER JOIN public.film_category AS fc ON f.film_id = fc.film_id
    INNER JOIN public.category AS c ON fc.category_id = c.category_id;
END;
$$;

-- Execute separately after creating the procedure:
-- CALL pa_practice.refresh_rental_report();
```

**Purpose:** Rebuild the reporting tables from current source data using one repeatable procedure.

**Understand the code**
- The opening `--` lines are comments documenting the proposed schedule; comments do not schedule execution.
- `CREATE OR REPLACE PROCEDURE` defines a callable procedure with no input parameters. Unlike the Part B function, it does not declare a scalar return value.
- `TRUNCATE TABLE` clears both reporting tables while retaining their definitions. The schema-qualified names ensure these statements target the reporting tables, not the source tables.
- `INSERT INTO` specifies eight destination columns. The following `SELECT` supplies eight corresponding values in the same order. Output aliases are unnecessary here because insertion maps by position.
- The function and six-table join chain reuse the extraction logic from Part D. There is no `ORDER BY` because the load does not require a particular display order.
- Each inserted detail row invokes the Part E trigger, which rebuilds the summary. No separate summary INSERT is needed in this procedure.
- The final `CALL` is commented out in this block. Creating the procedure does not run it.

**Talking points:** Describe the flow as clear, reload, automatically aggregate. Explain why clearing both tables prevents old totals from being counted again on refresh. Emphasize that this is a full historical refresh, not just an incremental load of last month's records.

**Example conversational explanation:**

The first thing my stored procedure does is clear both reporting tables using TRUNCATE. I clear both because every detail insert fires the trigger. If I left the old summary records in place, I could count the same payments twice. Next, INSERT INTO identifies the destination columns and the SELECT supplies the matching values in the same order, using the same source joins and month transformation from Part D. As those rows are inserted, the trigger automatically rebuilds the summary. There is no date filter, so this is a full historical refresh, not just a load of last month's records. The comments document the intended schedule, and creating the procedure does not execute it.

**Check your understanding**

**Q: What would happen if only the detail table were cleared?**

**Answer:** The old summary rows would remain. Reloading the detail would fire the trigger again and add payments to the existing totals, potentially double-counting revenue and payment counts. That is why both tables are truncated.

**Q: What would happen if the trigger were missing?**

**Answer:** Assuming the remaining load succeeds, the detail table would be populated but the summary would remain empty after truncation. The procedure relies on the trigger to rebuild the summary; it has no separate summary insert.

**Q: Has full execution and repeatability been verified?**

**Answer:** Not yet in the submission draft. The single-payment trigger test passed, but I still need to execute the procedure and compare counts and revenue, then repeat the refresh to confirm consistent results.

## F1. Calling and scheduling the procedure

```sql
CALL pa_practice.refresh_rental_report();
```

**Purpose:** Invoke the procedure manually or from a scheduled SQL job.

**Understand the code:** `CALL` executes the named PostgreSQL procedure; the empty parentheses indicate no arguments. Unlike the commented line in Part F, this statement is executable.

**Talking points:** Explain that pgAgent would run this exact statement in the `dvdrental` database on the first day of each month at 2:00 AM local business time (12 scheduled runs annually). The job needs a running scheduling service, appropriate database permissions, the correct time zone, and execution-history monitoring. This is a proposed design, not an installed or tested job in the lab.

**Example conversational explanation:**

This CALL statement actually executes the procedure I defined in Part F. To automate it, I would configure a pgAgent job with a SQL step targeting the dvdrental database and use this exact statement. I would schedule it for 2 AM on the first day of each month, verify the scheduling time zone and database permissions, and monitor the job history for failures. That would provide 12 scheduled refreshes per year. The procedure contains the refresh logic, while pgAgent determines when it runs. I am describing how I would automate it, rather than claiming that the scheduled job is already deployed.

**Check your understanding**

**Q: Does creating the procedure or adding a comment schedule it?**

**Answer:** No. The procedure defines the refresh and the comment documents the intended schedule. A running pgAgent service would execute CALL through a configured SQL job with appropriate permissions.

**Q: Why monthly?**

**Answer:** The business question focuses on monthly category revenue. A proposed refresh on the first day of every month at 2:00 AM local business time provides 12 scheduled runs per year and is intended to reduce disruption. It is a proposed schedule, not a deployed job.

## Final rehearsal: connect the pieces

Without reading, explain how the month function supports the extraction, how the detail table feeds the trigger, and how the procedure rebuilds the report. Finish by explaining how management uses monthly category revenue to make inventory and promotion decisions. Describe observed results as observed and expected results as expected.
