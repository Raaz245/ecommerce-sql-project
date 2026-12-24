# E-Commerce Sales Intelligence System

**End-to-End SQL Analytics Project | PostgreSQL | Olist Brazilian E-Commerce Dataset**

## Project Overview

The goal of this project is to analyse an e-commerce marketplace using SQL and understand how different parts of the business are performing.

Using the Olist Brazilian E-Commerce Public Dataset, I will investigate customer behaviour, sales performance, product categories, seller performance, payment patterns, and delivery operations.

Rather than focusing only on writing SQL queries, I want to approach this project from a business perspective: identify problems, investigate their causes, discover opportunities, and turn data into meaningful business recommendations.

## Business Questions

Throughout this project, I aim to answer the following questions:

**Customer Behaviour**
- Why do most customers not make repeat purchases?
- What does customer retention look like?
- Which customer segments contribute the most business value?

**Sales & Revenue**
- How is the marketplace performing in terms of orders and revenue?
- How does revenue change over time?
- Which product categories generate the most revenue?
- Where are the biggest opportunities for revenue growth?

**Product & Seller Performance**
- Which products and categories perform best?
- Which sellers contribute the most to marketplace revenue?
- Are some sellers consistently underperforming?

**Delivery & Customer Experience**
- How frequently are orders delivered late?
- Does delivery performance influence customer satisfaction?
- What factors are associated with poor customer reviews?

**Payment Analysis**
- Which payment methods are most popular?
- How do customers use instalment payments?
- What patterns can be identified in transaction values?

The final objective is to use the findings to identify areas where the business can improve revenue, customer retention, seller performance, and overall customer experience.

## Dataset

**Source:** Olist Brazilian E-Commerce Public Dataset  
**Period:** 2016–2018

The dataset contains information across multiple tables covering customers, orders, order items, products, sellers, payments, reviews, and geographical locations.

## Tools & Technologies

- PostgreSQL – Data analysis and querying
- pgAdmin – SQL development environment
- Git & GitHub – Version control and project documentation
- Power BI – Planned for interactive data visualisation

## Project Workflow

1. Exploratory Data Analysis (EDA)
2. Data Quality Assessment
3. Business Performance Analysis
4. Customer Analysis
5. Product Analysis
6. Seller Analysis
7. Delivery & Operations Analysis
8. Payment Analysis
9. Advanced SQL Analytics
10. Power BI Dashboard
11. Business Insights & Recommendations







#### 1. Exploratory Data Analysis (EDA)

**Status: Completed**

Started by exploring the Olist dataset to understand its structure, size, distributions, and general patterns before moving into business analysis.

The exploration covered:

- **Dataset Overview:** Examined record counts across tables, dataset date range, and table structures.
- **Data Distribution:** Analysed order statuses, payment methods, review scores, product categories, and customer distribution across states and cities.
- **Numerical Exploration:** Investigated product prices, freight values, and payment values using minimum, maximum, average, median, and standard deviation.
- **Temporal Exploration:** Explored yearly, monthly, and day-of-week order patterns.

**Outcome:** Developed an initial understanding of the dataset and identified areas for deeper business investigation.

---

## 2. Data Quality Assessment

**Status: Completed**

After exploring the dataset, I performed data quality checks to identify potential issues that could affect the accuracy of further analysis.

The assessment covered:

- **Duplicate Records:** Checked duplicate identifiers across major tables.
- **Primary Key Integrity:** Checked for missing primary identifiers.
- **Missing Values:** Identified NULL values in important analytical columns across customers, orders, products, sellers, payments, and reviews.
- **Referential Integrity:** Checked relationships between related tables to identify orphan records.
- **Numerical Validation:** Investigated negative prices, freight values, payment values, invalid review scores, and payment instalments.
- **Date Consistency:** Checked order timestamps for inconsistent date sequences.

**Outcome:** Established an initial understanding of data quality and identified potential issues that need consideration during further analysis.

## Project Structure

```text
ecommerce-sql-project/
│
├── 01_exploratory_analysis.sql
├── README.md
```

Additional SQL files and the final dashboard will be added as the project progresses.

## Expected Outcome

By the end of this project, I aim to demonstrate how SQL can be used to investigate real-world business problems, uncover meaningful patterns, and support data-driven decisions.

The final deliverables will include organised SQL scripts, documented business findings, actionable recommendations, and an interactive Power BI dashboard.

**Project Status:** In Progress

