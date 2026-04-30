-- Mobility BI SQL Analytics Work Sample
-- Advanced SQL examples for KPI governance, reporting infrastructure, trend analysis, and data quality checks.
-- The syntax is designed to be portable and can be adapted for BigQuery, Redshift, Snowflake, or similar analytics warehouses.

-- 1. Governed monthly KPI table using CTEs and clear definitions

WITH trip_base AS (
    SELECT
        t.trip_id,
        t.market_id,
        m.market_name,
        DATE_TRUNC('month', t.trip_date) AS trip_month,
        t.trip_status,
        t.wait_time_minutes,
        t.trip_duration_minutes,
        t.distance_miles,
        CASE WHEN t.trip_status = 'Completed' THEN 1 ELSE 0 END AS completed_trip_flag,
        CASE WHEN t.trip_status = 'Cancelled' THEN 1 ELSE 0 END AS cancelled_trip_flag
    FROM synthetic_trip_events t
    LEFT JOIN synthetic_market_reference m
        ON t.market_id = m.market_id
),

service_base AS (
    SELECT
        trip_id,
        COUNT(*) AS service_event_count,
        SUM(CASE WHEN event_category = 'Reliability' THEN 1 ELSE 0 END) AS reliability_event_count,
        SUM(CASE WHEN event_category = 'Safety Review' THEN 1 ELSE 0 END) AS safety_review_event_count
    FROM synthetic_service_events
    GROUP BY trip_id
),

joined AS (
    SELECT
        tb.*,
        COALESCE(sb.service_event_count, 0) AS service_event_count,
        COALESCE(sb.reliability_event_count, 0) AS reliability_event_count,
        COALESCE(sb.safety_review_event_count, 0) AS safety_review_event_count
    FROM trip_base tb
    LEFT JOIN service_base sb
        ON tb.trip_id = sb.trip_id
)

SELECT
    market_id,
    market_name,
    trip_month,
    COUNT(DISTINCT trip_id) AS total_trips,
    SUM(completed_trip_flag) AS completed_trips,
    ROUND(SUM(completed_trip_flag) * 1.0 / COUNT(DISTINCT trip_id), 4) AS trip_completion_rate,
    ROUND(SUM(cancelled_trip_flag) * 1.0 / COUNT(DISTINCT trip_id), 4) AS cancellation_rate,
    ROUND(AVG(wait_time_minutes), 2) AS avg_wait_time_minutes,
    ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration_minutes,
    ROUND(SUM(service_event_count) * 1000.0 / COUNT(DISTINCT trip_id), 2) AS service_events_per_1000_trips,
    ROUND(SUM(reliability_event_count) * 1000.0 / COUNT(DISTINCT trip_id), 2) AS reliability_events_per_1000_trips,
    ROUND(SUM(safety_review_event_count) * 1000.0 / COUNT(DISTINCT trip_id), 2) AS safety_review_events_per_1000_trips
FROM joined
GROUP BY market_id, market_name, trip_month
ORDER BY trip_month, market_name;


-- 2. Rolling 3-month trend metrics using window functions

WITH monthly_kpis AS (
    SELECT
        market_id,
        market_name,
        trip_month,
        total_trips,
        trip_completion_rate,
        reliability_events_per_1000_trips,
        safety_review_events_per_1000_trips
    FROM monthly_market_kpi_summary
)

SELECT
    market_id,
    market_name,
    trip_month,
    total_trips,
    trip_completion_rate,
    AVG(trip_completion_rate) OVER (
        PARTITION BY market_id
        ORDER BY trip_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS rolling_3_month_completion_rate,
    reliability_events_per_1000_trips,
    AVG(reliability_events_per_1000_trips) OVER (
        PARTITION BY market_id
        ORDER BY trip_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS rolling_3_month_reliability_events,
    safety_review_events_per_1000_trips,
    AVG(safety_review_events_per_1000_trips) OVER (
        PARTITION BY market_id
        ORDER BY trip_month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS rolling_3_month_safety_review_events
FROM monthly_kpis
ORDER BY market_name, trip_month;


-- 3. Month-over-month change detection for executive reporting

WITH ranked_kpis AS (
    SELECT
        market_id,
        market_name,
        trip_month,
        trip_completion_rate,
        reliability_events_per_1000_trips,
        LAG(trip_completion_rate) OVER (
            PARTITION BY market_id ORDER BY trip_month
        ) AS previous_completion_rate,
        LAG(reliability_events_per_1000_trips) OVER (
            PARTITION BY market_id ORDER BY trip_month
        ) AS previous_reliability_event_rate
    FROM monthly_market_kpi_summary
)

SELECT
    market_id,
    market_name,
    trip_month,
    trip_completion_rate,
    previous_completion_rate,
    ROUND(trip_completion_rate - previous_completion_rate, 4) AS completion_rate_change,
    reliability_events_per_1000_trips,
    previous_reliability_event_rate,
    ROUND(reliability_events_per_1000_trips - previous_reliability_event_rate, 2) AS reliability_event_rate_change,
    CASE
        WHEN trip_completion_rate - previous_completion_rate >= 0.02 THEN 'Improving'
        WHEN trip_completion_rate - previous_completion_rate <= -0.02 THEN 'Declining'
        ELSE 'Stable'
    END AS completion_trend_status
FROM ranked_kpis
WHERE previous_completion_rate IS NOT NULL
ORDER BY trip_month DESC, ABS(trip_completion_rate - previous_completion_rate) DESC;


-- 4. Deep dive into routes with elevated issue rates

SELECT
    t.market_id,
    m.market_name,
    t.route_type,
    COUNT(DISTINCT t.trip_id) AS total_trips,
    ROUND(AVG(t.wait_time_minutes), 2) AS avg_wait_time_minutes,
    ROUND(SUM(CASE WHEN t.trip_status = 'Completed' THEN 1 ELSE 0 END) * 1.0 / COUNT(DISTINCT t.trip_id), 4) AS completion_rate,
    ROUND(COUNT(se.event_id) * 1000.0 / COUNT(DISTINCT t.trip_id), 2) AS service_events_per_1000_trips
FROM synthetic_trip_events t
LEFT JOIN synthetic_service_events se
    ON t.trip_id = se.trip_id
LEFT JOIN synthetic_market_reference m
    ON t.market_id = m.market_id
GROUP BY t.market_id, m.market_name, t.route_type
HAVING COUNT(DISTINCT t.trip_id) >= 25
ORDER BY service_events_per_1000_trips DESC;


-- 5. Data quality checks for reporting infrastructure

SELECT
    COUNT(*) AS total_trip_records,
    COUNT(DISTINCT trip_id) AS distinct_trip_ids,
    SUM(CASE WHEN trip_id IS NULL THEN 1 ELSE 0 END) AS missing_trip_id,
    SUM(CASE WHEN market_id IS NULL THEN 1 ELSE 0 END) AS missing_market_id,
    SUM(CASE WHEN trip_date IS NULL THEN 1 ELSE 0 END) AS missing_trip_date,
    SUM(CASE WHEN wait_time_minutes < 0 THEN 1 ELSE 0 END) AS invalid_wait_time,
    SUM(CASE WHEN trip_duration_minutes < 0 THEN 1 ELSE 0 END) AS invalid_trip_duration,
    SUM(CASE WHEN trip_status NOT IN ('Completed', 'Cancelled', 'Interrupted') THEN 1 ELSE 0 END) AS invalid_trip_status
FROM synthetic_trip_events;


-- 6. KPI dictionary style output for metric governance

SELECT 'trip_completion_rate' AS metric_name,
       'Completed trips divided by total trips' AS metric_definition,
       'Monthly market KPI dashboard' AS reporting_use_case
UNION ALL
SELECT 'reliability_events_per_1000_trips',
       'Reliability service events divided by total trips, multiplied by 1,000',
       'Reliability trend monitoring'
UNION ALL
SELECT 'safety_review_events_per_1000_trips',
       'Safety review events divided by total trips, multiplied by 1,000',
       'Safety and quality leadership reporting'
UNION ALL
SELECT 'avg_wait_time_minutes',
       'Average minutes between request and service start',
       'Service quality monitoring';
