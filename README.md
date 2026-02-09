# TrackA BI – End-to-End Business Intelligence Pipeline

## Project Overview
TrackA BI is an end-to-end Business Intelligence project designed to simulate a **production-style analytics pipeline**.  
The project demonstrates how raw, messy data can be transformed into a clean, reliable, and scalable analytics solution used for executive decision-making.

The pipeline follows industry best practices:
- Raw data ingestion
- SQL-based data cleaning and modeling
- Star schema design
- Power BI reporting
- Refresh-ready architecture

This project was built to showcase **real-world BI and analytics skills**, not just dashboarding.

---

## Business Objective
The goal of this project is to answer core business questions such as:
- How much revenue is the business generating?
- Which products and campaigns drive the most revenue?
- Who are the top customers?
- How does revenue trend over time?

The final output is an **executive-level Power BI dashboard** that provides a clear overview of sales, customers, products, and marketing performance.

---

## Architecture Overview

**Data Flow:**

CSV Files (Raw Data)
↓
SQL Server – RAW Schema
↓
SQL Server – STAGING (STG) Views
↓
SQL Server – DATA WAREHOUSE (DW) Star Schema
↓
Power BI Desktop / Power BI Service


---

## Technologies Used
- **SQL Server** – Data storage, transformation, and modeling
- **T-SQL** – ETL logic, data quality checks, star schema creation
- **Power BI Desktop** – Data modeling, DAX measures, dashboard design
- **Power BI Service (planned)** – Scheduled refresh
- **GitHub** – Version control and project documentation

---

## Data Layers Explained

### RAW Layer
- Stores data exactly as received from CSV files
- No transformations applied
- Acts as a historical landing zone
- Enables safe reprocessing if source data changes

### STAGING (STG) Layer
- Implemented as SQL views
- Cleans and standardizes data:
  - Trims whitespace
  - Converts empty strings to NULL
  - Standardizes text fields
- Prepares data for analytics and modeling

### DATA WAREHOUSE (DW) Layer
- Implemented using a **star schema**
- Optimized for reporting performance and clarity

**Dimensions**
- dim_customer  
- dim_product  
- dim_campaign  
- dim_date  

**Fact Tables**
- fact_orders  
- fact_order_items  
- fact_marketing_spend  

Surrogate keys are used for all dimensions to improve performance and ensure stable relationships.

---

## Data Quality & Modeling Decisions
- Fact table grain is explicitly enforced
- No fact-to-fact relationships
- Single-direction filtering to avoid ambiguity
- Product revenue calculated at line-item level
- Data quality checks for duplicates and orphan records

---

## Power BI Dashboard

### Key KPIs
- Total Revenue (ZAR)
- Total Orders
- Average Order Value (ZAR)

### Visual Insights
- Monthly revenue trend
- Revenue by campaign
- Top products by revenue
- Top customers by revenue

### Interactivity
- Date range slicer
- Product slicer
- Campaign slicer

The dashboard is designed as an **executive overview**, prioritizing clarity over complexity.

---

## Refresh & Scheduling
The solution is **refresh-ready**.

In production, refresh would be handled via:
- Power BI Service scheduled refresh, or
- SQL Server Agent / external schedulers

---

## Repository Structure


track-a-bi-project/
│
├── data/
│ └── raw/
│
├── sql/
│ ├── step_01_to_05_raw_load_staging.sql
│ ├── step_06_star_schema.sql
│ └── step_06b_fix_fact_orders_grain.sql
│
├── powerbi/
│ ├── tracka_dashboard.pbix
│ └── tracka_dashboard_template.pbit
│
└── README.md


---

## Skills Demonstrated
- SQL ETL and data modeling
- Star schema design
- Data quality enforcement
- Power BI modeling and DAX
- Business-focused dashboard design
- Production-oriented BI thinking

---

## Author
Built as a portfolio project to demonstrate real-world Business Intelligence and Analytics capabilities.

## Scheduling & Automation Design

Due to the use of a personal Power BI account, the report is not published to Power BI Service.
However, the solution is designed to be fully refresh-ready.

In a production environment, data refresh would be automated using one of the following approaches:

- Power BI Service scheduled refresh via On-Premises Data Gateway
- SQL Server Agent jobs to refresh source tables on a defined schedule
- CI/CD pipelines for report promotion across environments

The data model and Power BI template (.pbit) are structured to support automated refresh without modification.
