# Mobility BI SQL Analytics Work Sample

## Overview
This project is a business intelligence and data analytics work sample focused on SQL-based reporting infrastructure, KPI governance, operational analytics, dashboard-ready data outputs, and executive-ready insights.

The project uses synthetic mobility operations data to demonstrate how large-scale operational events can be transformed into reliable metrics for leadership, product, operations, safety, reliability, and engineering teams.

This project uses synthetic data only and does not include any confidential company, customer, vehicle, trip, location, or operational data.

## Business Problem
A mobility operations analytics team needs consistent reporting infrastructure to track service quality, reliability, safety-related events, throughput, and operational performance across markets and time periods.

The goal is to help cross-functional teams answer questions like:

- Are reliability and service quality improving over time?
- Which markets or routes need deeper investigation?
- Where are operational delays, disruptions, or incident rates increasing?
- Which KPIs should be standardized for executive reporting?
- How can SQL pipelines create consistent dashboard-ready outputs?
- What trends should be communicated to leadership?

## Key Skills Demonstrated
- Advanced SQL
- BI reporting infrastructure
- KPI design and governance
- Window functions
- CTEs
- Complex joins
- Data quality checks
- Large-scale analytics design
- Dashboard-ready output tables
- Executive reporting
- Trend analysis
- Operational reliability analytics
- Data storytelling

## Files
- `README.md`: Project overview
- `mobility_bi_pipeline.py`: Python workflow to generate dashboard-ready KPI outputs
- `advanced_sql_reporting_queries.sql`: Advanced SQL examples using CTEs, joins, window functions, KPI definitions, and data quality checks
- `synthetic_trip_events.csv`: Synthetic trip-level operations data
- `synthetic_service_events.csv`: Synthetic service and reliability event data
- `synthetic_market_reference.csv`: Synthetic market reference table
- `kpi_summary_output.csv`: Dashboard-ready KPI summary by market and month
- `reliability_trend_output.csv`: Reliability and completion trend output
- `incident_rate_output.csv`: Safety and issue-rate monitoring output
- `leadership_bi_insights_report.md`: Executive-style insight summary

## Core KPIs
- Total trips
- Completed trips
- Trip completion rate
- Cancellation rate
- Average wait time
- Average trip duration
- Service event rate
- Reliability issue rate
- Incident rate per 1,000 trips
- Market-level trend change
- Rolling 3-month completion rate
- Rolling 3-month incident rate

## Why This Matters
A strong BI analyst does more than create charts. The analyst defines trusted metrics, writes high-quality SQL, builds scalable reporting tables, validates data quality, and translates trends into clear recommendations for technical and non-technical stakeholders.

This work sample shows how operational data can be structured into governed, reusable, and leadership-ready analytics.

## Note
All data in this project is synthetic and created only for demonstration purposes.
