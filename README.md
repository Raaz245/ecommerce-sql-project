# E-Commerce Sales Intelligence System

SQL analysis of the Olist Brazilian E-Commerce dataset (2016–2018) using PostgreSQL.

**Status:** In progress. Exploratory analysis and initial data quality checks are done. Business analysis comes next.

## Key Highlights

- **97.0%** of orders are delivered.
- **São Paulo state** holds **42.0%** of customer records.
- **November 2017** was the peak month, with **7,544** orders.
- **77.1%** of reviews score 4 or 5.

## Business Questions

- How do orders and revenue change over time?
- Do customers buy again?
- Which categories and sellers contribute the most?
- Do late deliveries affect review scores?

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), available on Kaggle. It covers customers, orders, order items, products, sellers, payments, reviews and geolocation.

## 1. Exploratory Data Analysis

Queries: [`01__Exploratory data analysis.sql`](01__Exploratory%20data%20analysis.sql)

The data covers 99,441 orders from September 2016 to October 2018.

### Order trend

<img width="1300" height="520" alt="monthly_orders" src="https://github.com/user-attachments/assets/151aa4a8-fd65-4b61-b430-9a9d0577a94f" />


- Orders grew through 2017 and peaked in November. **So what:** check daily orders for a Black Friday effect, and plan seller and delivery capacity for November.
- Monday is the busiest day (16,196 orders) and Saturday the quietest (10,887). **So what:** test campaign timing around this pattern.

### Customers and products

- São Paulo (42.0%), Rio de Janeiro (12.9%) and Minas Gerais (11.7%) lead by customer records. **So what:** these three states are the priority for delivery and marketing analysis.
- Bed, bath & table (9.2%), sports & leisure (8.7%) and furniture & decor (8.1%) have the most products listed. This measures catalogue size, not sales.

### Prices and payments

| Measure (R$) | Median | Average | Maximum |
|---|---|---|---|
| Item price | 74.99 | 120.65 | 6,735.00 |
| Freight | 16.26 | 19.99 | 409.68 |
| Payment value | 100.00 | 154.10 | 13,664.08 |

- A few high values pull averages above medians. **So what:** report the median for a typical value.
- Credit cards make up 73.9% of payment records and boleto 19.0%. **So what:** these two checkout methods matter most.

### Reviews

<img width="910" height="520" alt="review_scores" src="https://github.com/user-attachments/assets/c608b776-7962-4a1b-90c8-7c8500e15c8c" />


- 11.5% of reviews score 1. **So what:** find out what these orders have in common, starting with delivery delays.

## 2. Data Quality Checks

Queries: [`02__Data Quality.sql`](02__Data%20Quality.sql)

| Check | Result | Note for analysis |
|---|---|---|
| Duplicate identifiers | 814 repeated `review_id` rows; none in other checked tables | Do not treat `review_id` alone as unique |
| Missing key fields | None found | Covers the fields tested |
| Negative prices, freight, payments | None | No action needed |
| Invalid review scores | None | No action needed |
| Instalments below 1 | 2 records | Exclude from instalment analysis |
| Inconsistent order dates | 166 orders | Review before delivery-time analysis |

## Roadmap

- [x] Exploratory data analysis
- [x] Initial data quality checks
- [ ] NULL and orphan record checks
- [ ] Sales and revenue analysis
- [ ] Customer, product and seller analysis
- [ ] Delivery and payment analysis
- [ ] Power BI dashboard
- [ ] Insights and recommendations

## Project Structure

```text
ecommerce-sql-project/
├── 01__Exploratory data analysis.sql
├── 02__Data Quality.sql
└── README.md
```

## How to Run

1. Download the dataset from Kaggle.
2. Create a PostgreSQL database and import the CSV files.
3. Name the tables `customers`, `geolocation`, `orders`, `order_items`, `payments`, `products`, `product_category_name_translation`, `reviews` and `sellers`.
4. Run the SQL files in order using pgAdmin or psql.

## Tools

PostgreSQL, pgAdmin, Git and GitHub. Power BI is planned for the dashboard.

## Author

**Shivam Kumar Yadav** ([GitHub](https://github.com/Raaz245))
