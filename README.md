Database, Data Quality and Filtering & Sorting (SQL)

Project: E-commerce Customer Behaviour & Marketing Analysis (2020–2026)
Course: DAP Major Capstone | Domain: Marketing | Sub-domain: Customer Relationship Management (CRM)
File: 01_database_quality_filtering.sql | Database: SQLite

Overview

This SQL file sets up the project database, checks that the imported data is reliable, and then uses filtering and sorting to pull out the first useful customer and order lists. It is one file with three parts that are meant to be run in order:

Part	Name	Purpose	Queries
1	Create Database	Builds the empty tables, keys and indexes	– (schema only)
2	Data Quality Checks	Confirms the data is complete, linked correctly and consistent	8
3	Filtering and Sorting	Extracts targeted lists using WHERE, ORDER BY, LIMIT and CASE	7
Dataset

Four related tables are loaded from four CSV files.

Table	Rows	One row per	Source CSV	Key columns
customers	8,000	customer	capestone_dataset_customers.csv (same content as customers.csv)	customer_id, country, membership_tier, acquisition_channel, total_spend_usd, days_since_last_purchase, churned
orders	25,000	order	orders.csv	order_id, customer_id, category, discount_pct, order_status, total_amount_usd
monthly_revenue	75	month (Jan 2020 – Mar 2026)	monthly_revenue.csv	year, month, orders, revenue_usd, new_customers
product_summary	140	product	product_summary.csv	category, product_name, total_orders, return_rate

Relationships

orders.customer_id → customers.customer_id (many orders per customer)
orders (category, product_name) ↔ product_summary (category, product_name)
Part 1: Create Database

Drops any old copy of the four tables and creates them fresh.

Primary keys: customer_id, order_id, (year, month), (category, product_name)
Foreign key: orders.customer_id references customers.customer_id
Data types: text for IDs and dates (ISO format YYYY-MM-DD), integers for counts and flags (churned, returned, newsletter_subscribed), real numbers for money and rates
Indexes (5): orders by customer, date and category/product; customers by tier and acquisition channel. These speed up the joins and filters used later.
Part 2: Data Quality Checks (8 queries)

Validates the imported data before any analysis, so that later findings can be trusted.

Query	Check	Why it matters
Q1	Row count of every table	Confirms the full file was imported
Q2	Orders whose customer is missing in customers	Finds broken links (orphan keys)
Q3	Customers with no order in orders	Shows customers who cannot be analysed at order level
Q4	Missing values in customer_rating and total_amount_usd	Decides how missing data is handled
Q5	Order status mix with order value	Shows how much value is Delivered, Returned, Cancelled or Processing
Q6	Customer table totals vs order-level totals	Tests whether the two tables agree
Q7	First and last order date, years covered	Confirms the time window and flags partial years
Q8	monthly_revenue vs Delivered orders by month	Confirms the monthly table is built from Delivered orders

What the checks found

Area	Result
Links between tables	No orphan orders: every order belongs to a valid customer
Customers without orders	337 customers have no order in the orders file
Missing values	customer_rating missing for 15,749 orders (63.0%), which is normal for optional feedback; total_amount_usd has no missing values
Order status	Delivered 81.99%, Returned 8.08%, Cancelled 5.82%, Processing 4.11%
Customer vs orders totals	Do not match: customer table shows 132,362 orders, the orders file holds 25,000
Monthly revenue table	Matches Delivered orders exactly in all 75 months
Time window	January 2020 to March 2026 (2026 is a partial year)

What this means for the analysis: the orders file appears to be a sample of activity, so customer-level results and order-level results should be analysed separately and not added together.

Part 3: Filtering and Sorting (7 queries)

Uses WHERE conditions, ORDER BY ranking, LIMIT and CASE bands to create ready-to-use lists.

Query	What it returns	Filter and sort logic
Q1	Top 15 active customers by lifetime spend	churned = 0, sorted by spend (high to low)
Q2	Active high-value customers going quiet (top 20)	churned = 0, no purchase for 90+ days, spend above $2,000, sorted by spend
Q3	Size and total lifetime spend of the Q2 group	Same filter as Q2, counted and summed
Q4	Churned customers worth winning back (top 15)	churned = 1, spend above $3,000, sorted by spend
Q5	Largest discounted orders since 2025 (top 10)	Delivered, from 2025-01-01, discount 20% or more, sorted by order value
Q6	Late deliveries with poor ratings (top 15)	Delivery 7+ days, rating 2.5 or below, sorted by delivery days
Q7	Customers and average spend by age band	CASE bands (18–24 to 55+), registered from 2025

Main result (Q2 and Q3): 362 active customers with spend above $2,000 have not purchased for 90+ days. Together they hold $1,561,229 in lifetime spend, which makes them the first group to contact for retention.

How to run

Requirements: SQLite (via the sqlite3 command line, DB Browser for SQLite or DBeaver). Python with pandas is needed only if you load the CSVs through Python.

Create the tables: run Part 1.
Load the data: import the four CSV files into the matching tables.
sqlite3 command line: .mode csv then .import --skip 1 <file>.csv <table> for each table
or Python: read each CSV with pandas.read_csv and write it with to_sql(..., if_exists="append")
Check the data: run Part 2 and confirm the row counts match the dataset table above.
Extract the lists: run Part 3.

Important: run Part 1 only once. It drops and recreates the tables, so running it again after loading erases the data. Parts 2 and 3 only read data and can be run any number of times.

Requirement checklist
Capstone requirement	Where it is covered
Importing the dataset into a database	Part 1 (schema) plus the CSV load step
Writing SQL queries	15 queries across Parts 2 and 3
Validating the data	Part 2 (joins, counts, aggregates, reconciliation)
Filtering and sorting data	Part 3
