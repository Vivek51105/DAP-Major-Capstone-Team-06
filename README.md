# sql/ folder – E-commerce Customer Behaviour & Marketing Analysis

| File | Purpose |
|---|---|
| `01_create_database.sql` | Schema (4 tables, keys, indexes) for SQLite |
| `build_database.py` | Loads the CSVs into `ecommerce.db` (`python build_database.py <csv_folder>`) |
| `02_data_quality_checks.sql` | Row counts, orphan keys, missing values, reconciliation of tables |
| `03_filtering_sorting.sql` | WHERE / ORDER BY / LIMIT / CASE: top customers, at-risk list, win-back list |
| `04_group_by_aggregates.sql` | GROUP BY, HAVING, aggregates: tier, channel, country, churn, category, discount, trend |
| `05_joins.sql` | INNER / LEFT / composite-key joins across customers, orders, product_summary |
| `06_business_insights.sql` | CTEs and window functions: Pareto, RFM, recency cliff, channel ranking, leakage |
| `run_all.py` | Runs scripts 02-06 and saves each result to `results/*.csv` |

Source files: `capestone_dataset_customers.csv` (identical to `customers.csv`), `orders.csv`, `monthly_revenue.csv`, `product_summary.csv`.

Run order: `python build_database.py data/` then `python run_all.py`.
