# 🛒 Amazon India Sales Analytics (FY 2024-25)

End-to-end data analytics project on **48,277 Amazon India order lines** (1 Apr 2024 – 31 Mar 2025), built with **Python, SQL, Excel and Power BI**.

![Excel dashboard](images/excel_dashboard.png)

---

## 📌 Business problem

An Amazon seller wants to understand its full financial year:
- How are sales trending month by month, and when is the peak season?
- Which products and product families drive revenue?
- Where are customers located, and how valuable are repeat customers?
- When do customers order, and do discounts actually increase basket size?

---

## 🧰 Tools and workflow

| Step | Tool | File |
|---|---|---|
| Data understanding, missing values, duplicates, cleaning, EDA, KPIs | Python (pandas, matplotlib) | [`notebooks/02_Cleaning_EDA_KPIs.ipynb`](notebooks/02_Cleaning_EDA_KPIs.ipynb) |
| 20 business questions (CTEs, window functions) | SQL | [`sql/amazon_sales_business_questions.sql`](sql/amazon_sales_business_questions.sql) · results in [`notebooks/03_SQL_Business_Analysis.ipynb`](notebooks/03_SQL_Business_Analysis.ipynb) |
| One-screen interactive dashboard (SUMIFS, dropdown filters) | Excel | [`excel/Amazon_Sales_Dashboard.xlsx`](excel/Amazon_Sales_Dashboard.xlsx) |
| 3-page dashboard with navigation and synced slicers | Power BI | [`powerbi/`](powerbi/) *(in progress)* |

```
Amazon-Sales-Analytics/
├── data/          raw CSV, cleaned CSV, KPI summary
├── notebooks/     Python cleaning + EDA, SQL analysis
├── sql/           20 business queries
├── excel/         Excel dashboard
├── powerbi/       Power BI dashboard
└── images/        charts and dashboard screenshots
```

---

## 🧹 Data cleaning highlights

- Found **82 disguised missing values** that `isnull()` misses: `#VALUE!` Excel errors and the year `1899` (Excel's value for a blank date). Kept the rows and labelled the customer type *Unknown*.
- **0 duplicate records.** Repeated order IDs are multi-product orders, not duplicates (grain = one product line per order).
- Dropped a duplicate column, an ID column destroyed by Excel scientific notation, and 3 single-value columns.
- Converted UTC timestamps to **IST** (1,914 rows changed date) and rebuilt all date fields, including Indian financial-year quarters.
- Standardised **200+ city spellings** and 29 state spellings using postal and state codes.
- Added business columns: net revenue after GST, discount %, product family, GST slab, data-quality flags.
- Reconciled the money chain: **GMV = MRP × quantity** and **Discount = GMV − Sales** hold for 100% of rows.

---

## 📊 Key KPIs

| KPI | Value |
|---|---|
| GMV (list-price value) | ₹1.26 Cr |
| Sales (amount customers paid) | ₹1.16 Cr |
| Net revenue after GST | ₹1.11 Cr |
| Orders | 40,429 |
| Average order value | ₹288 |
| Discount (% of GMV) | 7.55% |
| Repeat-customer share of sales | 64.3% |

---

## 💡 Key insights

| Monthly sales trend | Top 10 products |
|---|---|
| ![Monthly sales](images/monthly_sales_trend.png) | ![Top products](images/top10_products.png) |

1. **Strong growth:** monthly sales grew **2.7×**, from ₹5.1 L (Apr 2024) to ₹13.9 L (Jan 2025). Sales rose every quarter, and Dec 2024 jumped **+31.7%** month over month.
2. **Product concentration:** one SKU (SGW00105) brings **35.8%** of sales, and **11 of 47 SKUs make 80%** of revenue (Pareto).
3. **Geography:** Bengaluru is **85.5%** of sales. Hyderabad (from Jun 2024) and Chennai (from Nov 2024) are new, growing markets.
4. **Retention:** repeat customers spend **₹337 per order vs ₹228** for new customers (+48%) and drive 64% of sales.
5. **Timing:** orders peak at **9–11 AM and 6–9 PM IST**; Monday is the busiest day.
6. **Discounts:** discounted lines have a higher value but **not more units** per order (1.21 vs 1.29), so discounts don't grow basket size.
7. **Basket size:** **87%** of orders contain a single product, while orders with 3+ products average ₹550 → a clear cross-sell opportunity.

| Sales by city | Orders by hour (IST) |
|---|---|
| ![City](images/sales_by_city.png) | ![Hour](images/orders_by_hour.png) |

---

## ✅ Recommendations

1. **Protect the hero product:** keep SGW00105 in stock and its pricing stable.
2. **Grow Hyderabad and Chennai:** reduce dependence on Bengaluru.
3. **Invest in retention:** loyalty offers for repeat customers, who spend 48% more.
4. **Bundle and cross-sell:** bigger baskets are worth about 2× more.
5. **Time promotions** for 9–11 AM and 6–9 PM.
6. **Review discounts:** they raise order value only on pricier items and don't add units.

---

## 🧠 SQL skills shown

`GROUP BY` · `HAVING` · `CASE WHEN` · subqueries · CTEs · `LAG()` for month-over-month growth · running totals with `SUM() OVER` · `ROW_NUMBER()` / `DENSE_RANK()` for top-N per group · Pareto (cumulative share) · cohort analysis.

---

## ▶️ How to run

1. Open [Google Colab](https://colab.research.google.com) → **File → Upload notebook** → `notebooks/02_Cleaning_EDA_KPIs.ipynb`.
2. Upload `data/Amazon_Sales_Cleaned.csv` with the 📁 Files panel, then **Runtime → Run all**. This creates `amazon_sales_final.csv`.
3. For SQL, open `notebooks/03_SQL_Business_Analysis.ipynb`, upload `data/amazon_sales_final.csv`, and run all. The queries also run in MySQL 8 and PostgreSQL.
4. Open `excel/Amazon_Sales_Dashboard.xlsx` in Microsoft Excel and use the yellow dropdowns to filter.

---

*All amounts are in INR. All orders are from the Amazon India channel.*
