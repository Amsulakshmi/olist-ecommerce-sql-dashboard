# Olist E-Commerce: SQL Analysis and Dashboard

SQL analysis of 98K Brazilian e-commerce orders with a Tableau dashboard: revenue trends, top categories, and how late deliveries hurt customer reviews.

![Dashboard](Olist%20E-Commerce%20Dashboard.png)

**Live dashboard:** [Tableau Public](https://public.tableau.com/app/profile/amsulakshmi.k.j/viz/olist_dashboard_17971479372210/OlistE-CommerceDashboard)

## Business question
Where does this e-commerce business make its money, and is delivery performance hurting customer satisfaction?

## Data
Olist Brazilian E-Commerce public dataset (Kaggle): orders, order items, customers, products, payments and reviews (99,441 orders). Amounts are in Brazilian Real (R$). Revenue = item price, excluding freight and canceled/unavailable orders.

## What I did
- Loaded 7 CSV tables into SQLite (DB Browser for SQLite)
- Wrote SQL with JOINs, CTEs, CASE WHEN and window functions (LAG, SUM OVER) in `analysis_queries.sql`
- Exported the result tables to CSV and built a Tableau Public dashboard

## Key findings
- 98,199 orders, R$13.49M revenue, R$137.42 average order value
- Monthly revenue grew from R$120K (Jan 2017) to R$849K (Aug 2018), peaking at R$1.0M in Nov 2017
- The top 10 categories bring in about 62% of revenue; watches_gifts has the highest order value (about R$214 per order)
- bed_bath_table is the 3rd largest category but has one of the lowest review scores (3.90)
- 97% of customers bought only once
- North and Northeast states wait much longer for delivery (AM 26 days, AL 25 days vs SP 9 days)
- About 8% of orders arrive late, and these score 2.57 on reviews vs 4.29 for on-time orders (an association, not proof of cause)

## Recommendations
1. Set more realistic delivery estimates and improve logistics in high-delay states such as AL, MA and PI
2. Prioritise improvements in Rio de Janeiro (RJ): large order volume with a 13.5% late rate
3. Run repeat-purchase campaigns, since 97% of customers never return
4. Review quality and delivery for low-rated, high-revenue categories like bed_bath_table

## Files
- `analysis_queries.sql`: all SQL queries
- `*.csv`: query results used in the dashboard
- `Olist E-Commerce Dashboard.png`: dashboard screenshot

**Tools:** SQL (SQLite), Tableau Public
