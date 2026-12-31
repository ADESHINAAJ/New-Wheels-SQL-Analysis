# New Wheels — Quarterly Sales & Customer Experience SQL Analysis

> **Context:** Capstone SQL project of the database / analytics module of my Data Science programme. New-Wheels is a simulated pre-owned-vehicle resale platform whose CEO commissioned a quarterly report after a year of declining sales and worsening online reviews. The brief was deliberately CEO-shaped: ten questions covering customer geography, brand preference, sentiment trajectory, revenue and quarter-over-quarter change, fulfilment time, and discount discipline — answered against a four-table relational warehouse (`customer_t`, `order_t`, `product_t`, `shipper_t`) of 1,000 orders and 994 customers covering FY 2018. I wrote the queries in MySQL 8.x with SQLite-compatible alternatives where the playground requires it, used CTEs, window functions (`RANK`, `LAG`) and conditional aggregation where they expressed the analytical intent most cleanly, and packaged the output as a CEO-readable submission report with an executive summary, headline KPIs, per-question analysis, and a recommendations section.
>
> **Revised after submission:** the ten queries are unchanged. I corrected the written report, where six rows of one table and several conclusions did not match the data, and added [follow-up checks](sql/Follow_Up_Checks.sql). See [What I corrected](#what-i-corrected-after-submission).

---

## The problem

New-Wheels' revenue, order volume and customer ratings had all been declining for several quarters, and the CEO needed a single, defensible quarterly report he could use to assess the health of the business and decide where to intervene. The leadership team did not need a model — they needed clean SQL, the right KPIs, and a narrative that joined the operational story (fulfilment, pricing, brand mix) to the financial story (revenue, basket size, decline rate). The deliverable had to be reproducible against the warehouse and readable by a non-technical executive in one sitting.

---

## What I built

A self-contained SQL analytics deliverable that answers ten CEO-level business questions against the New-Wheels relational schema and packages the findings as a structured submission report. The work has four parts: (1) a single, well-commented SQL solution file (`sql/New_Wheels_Solution_Queries.sql`) covering all ten questions in MySQL 8.x syntax with SQLite-equivalent date arithmetic supplied where the project specification required it; (2) a written submission report (`docs/New_Wheels_SQL_Project_Report.docx`) containing an executive summary, business-metrics overview, question-by-question analysis with observation-and-insight commentary, and a strategic-recommendations section; (3) a second SQL file (`sql/Follow_Up_Checks.sql`) that tests the explanations given in the report; (4) the underlying artefacts a reviewer needs to reproduce the work — the data dictionary, the ER diagram, and the original SQL dump file.

---

## Technical choices (and why)

- **Common Table Expressions for the multi-step queries.** Q3 (most-preferred maker per state) and Q7 (quarter-over-quarter revenue change) are both two-step computations. Expressing them as named CTEs makes the intermediate result explicit and reviewable — the alternative of a nested subquery is harder to read and harder to debug.
- **`RANK()` window function for the per-state preference question.** The question asks for the rank-1 maker per state. `RANK() OVER (PARTITION BY state ORDER BY customer_count DESC)` makes the partitioning explicit, surfaces ties honestly (several small states have multi-way ties), and leaves the result deterministic.
- **`LAG()` for quarter-over-quarter % change.** Computing QoQ deltas with a self-join is fragile and easy to get wrong; `LAG(net_revenue) OVER (ORDER BY quarter_number)` does it in one line and keeps the formula identical to how an analyst would write it on a whiteboard.
- **Conditional aggregation for the feedback distribution.** Q5 needed a single row per quarter with five percentage columns; `100.0 * SUM(CASE WHEN customer_feedback = 'Very Bad' THEN 1 ELSE 0 END) / COUNT(*)` pivots the categorical column directly inside the aggregate, avoiding a separate cross-tab step.
- **`CASE` mapping of the feedback labels to 1–5.** The brief specified the numeric mapping (Very Bad = 1 … Very Good = 5). Putting the `CASE` inside a subquery and averaging the result gives one rating per quarter that is easy to compare over the year.
- **MySQL `DATEDIFF` with a SQLite `julianday` equivalent.** The MySQL form is the natural one; the project specification also has to run in the SQLite-based SQL Playground, so I supplied both versions in the same file with a comment explaining when to use which.
- **Discount stored and treated as a fraction.** The `discount` column is a decimal between 0 and 1. Net revenue is computed as `quantity * vehicle_price * (1 - discount)`, which is the form most consistent with how list-price-minus-discount is reported on a receipt.

---

## The outcome

- **Total FY18 net revenue: $48.61M across 1,000 orders and 994 unique customers — every customer in the warehouse has placed at least one order.**
- **Net revenue declined every quarter: $18.03M → $13.12M → $8.88M → $8.57M, a 52.5% drop across the year and three consecutive negative quarter-over-quarter readings (−27.2%, −32.3%, −3.5%).**
- **Average customer rating fell from 3.55 in Q1 to 2.40 in Q4 (a 32% decline on a 1–5 scale).** The share of negative feedback ("Bad" + "Very Bad") rose from 22.3% in Q1 to 59.8% in Q4.
- **Two things explain most of the revenue fall: fewer orders and deeper discounts.** The average discount rose from 54% in Q1 to 70% in Q3, then eased to 64% in Q4. Discounts account for about 58% of the fall from Q1 to Q3 and about 30% of the fall over the full year. Fewer orders account for most of the rest.
- **Average days-to-ship tripled across the year — from 57 days in Q1 to 174 days in Q4.** This is a serious service problem, but the data does not show that it caused the fall in ratings. The quarterly averages move together, yet across the 1,000 individual orders the correlation is only −0.09, and within each quarter it is close to zero.
- **Brand mix is broad.** Customers come from 48 states and the District of Columbia, with California, Texas and Florida the three largest markets. Chevrolet, Ford, Toyota, Pontiac and Dodge are the top-5 makers. Chevrolet ranks first in 17 of the 49 places, the most of any maker, and in 7 of them without a tie.
- **The discount problem is platform-wide.** The average is 61%, and it varies by only about 6 percentage points across the 16 credit-card types, so it is not tied to a payment channel.
- **The submission report translates these numbers into four recommendations** — fix the fulfilment pipeline, restore pricing discipline, re-engage the existing customer base, and instrument the right weekly KPIs.

---

## What failed or what I tried

- **First instinct on Q3 was a self-join.** Returning the maker with the highest customer count per state via a correlated subquery worked but produced unwieldy SQL and hid ties. Switching to a `RANK()` window inside a CTE made the partitioning explicit, surfaced multi-way ties honestly, and gave a shorter query.
- **First instinct on Q7 was joining the table to itself by `quarter_number - 1`.** It worked for FY18 but would have broken on year boundaries and on missing quarters. `LAG(net_revenue) OVER (ORDER BY quarter_number)` is the right primitive for sequential-period comparisons and is the form I would use on any subsequent quarterly report.
- **Initial feedback-distribution query used a separate aggregate per category.** Five queries plus a manual cross-tab in the report. Refactoring into conditional aggregation (`SUM(CASE WHEN ... THEN 1 ELSE 0 END) / COUNT(*)`) reduced the work to one query and produced exactly the row shape the report needed.
- **First pass on Q10 used `DATEDIFF` only.** The project spec required SQLite compatibility for the SQL Playground; `DATEDIFF` is MySQL-specific. I added a `julianday(ship_date) - julianday(order_date)` variant alongside it and noted the dialect difference inline.
- **I first treated a correlation of four averages as proof.** Days-to-ship and rating correlate at almost −1.0 across the four quarterly averages, so the submitted report called shipping the main driver of falling ratings. Testing the 1,000 individual orders showed that the link disappears within each quarter. Both got worse over the year, which is not the same as one causing the other.

---

## What I corrected after submission

| Submitted report | Corrected |
|---|---|
| Six of the 17 states in the Q3 table did not match the query (New York, Ohio, Michigan, Pennsylvania, Virginia, Washington) | Table now matches the query output |
| Shipping time was the strongest driver of falling ratings | Not supported by the order-level data |
| Discounts were reported only by credit-card type | Added the change over time: 54% → 60% → 70% → 64% |
| Q4 was the only quarter rated below 3 | Q3 (2.96) was below 3 as well |
| Audit the four largest shippers | Not possible: each of the 1,000 shippers handled one order |
| Expected margin gain of 20–25% | Removed: the data has no costs |

---

## Production and scale thinking

- **Reproducibility.** The dump file, the data dictionary and the two SQL files are all in the repository. I tested the steps below from an empty MySQL 8.0 server, and checked the results with a separate calculation in Python.
- **Portability across engines.** Queries are written in standard SQL where possible. The one engine-specific construct — date arithmetic in Q10 — has both a MySQL and a SQLite form supplied in the same file with a comment explaining when each runs. The dump file itself is in MySQL format and does not load directly into SQLite. The follow-up checks are MySQL only.
- **Operational reporting cadence.** The report flags that quarterly cadence is too slow for a business deteriorating this fast. The recommendations include a weekly dashboard with the eight Section-3 KPIs plus three operational metrics — orders-aged > SLA, average discount %, and Very-Bad-feedback share.
- **Adapting to a wider warehouse.** The queries are written so that adding new dimensions (`region`, `customer_segment`, `vehicle_segment`) requires changing only the `GROUP BY` clause, not the join structure — useful when the same report is repointed at a wider fact table downstream.
- **Validation against an independent slice.** For any future quarter, the same query pack can be re-run against a date-filtered view and the new KPIs slotted into the same report template, so the deliverable is not a one-off — it is a quarterly artefact with a stable layout.

---

## Repository structure

```
new-wheels-sql-analysis/
├── README.md                                  (this file)
├── sql/
│   ├── New_Wheels_Solution_Queries.sql        # All 10 question solutions (MySQL + SQLite)
│   └── Follow_Up_Checks.sql                   # Tests of the report's explanations (MySQL)
├── data/
│   └── new_wheels_project_dumpfile.sql        # Full warehouse dump for reproducibility
├── docs/
│   ├── New_Wheels_SQL_Project_Report.docx     # Written report, revised (exec summary + analysis + recs)
│   ├── schema.md                              # 4-table relational schema (ER diagram)
│   └── new_wheels_sales_data_dictionary.txt   # Column-level definitions
└── .gitignore
```

---

## How to reproduce

```bash
# MySQL 8.x (recommended)
# The dump does not create the database, so create it first
mysql -u root -p -e "CREATE DATABASE new_wheels"
mysql -u root -p new_wheels < data/new_wheels_project_dumpfile.sql
mysql -u root -p new_wheels < sql/New_Wheels_Solution_Queries.sql
mysql -u root -p new_wheels < sql/Follow_Up_Checks.sql

# SQLite, if the four tables are already loaded (as in the SQL Playground):
# remove the USE line and use the commented julianday() form for Q10
```

---

## Links

- GitHub: [new-wheels-sql-analysis](https://github.com/ADESHINAAJ/new-wheels-sql-analysis)
- Schema: [`docs/schema.md`](docs/schema.md)
- Full written report: see `docs/New_Wheels_SQL_Project_Report.docx`
