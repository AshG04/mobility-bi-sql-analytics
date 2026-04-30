import pandas as pd
from pathlib import Path

TRIP_FILE = "synthetic_trip_events.csv"
SERVICE_FILE = "synthetic_service_events.csv"
MARKET_FILE = "synthetic_market_reference.csv"
OUTPUT_DIR = Path("outputs")
OUTPUT_DIR.mkdir(exist_ok=True)


def load_data():
    trips = pd.read_csv(TRIP_FILE)
    service = pd.read_csv(SERVICE_FILE)
    markets = pd.read_csv(MARKET_FILE)

    trips["trip_date"] = pd.to_datetime(trips["trip_date"], errors="coerce")
    service["event_date"] = pd.to_datetime(service["event_date"], errors="coerce")

    return trips, service, markets


def create_kpi_summary(trips: pd.DataFrame, service: pd.DataFrame, markets: pd.DataFrame) -> pd.DataFrame:
    trips = trips.copy()
    trips["trip_month"] = trips["trip_date"].dt.to_period("M").astype(str)
    trips["completed_trip_flag"] = (trips["trip_status"] == "Completed").astype(int)
    trips["cancelled_trip_flag"] = (trips["trip_status"] == "Cancelled").astype(int)

    service_summary = (
        service.groupby("trip_id", as_index=False)
        .agg(
            service_event_count=("event_id", "nunique"),
            reliability_event_count=("event_category", lambda x: (x == "Reliability").sum()),
            safety_review_event_count=("event_category", lambda x: (x == "Safety Review").sum())
        )
    )

    joined = trips.merge(service_summary, on="trip_id", how="left")
    joined[["service_event_count", "reliability_event_count", "safety_review_event_count"]] = (
        joined[["service_event_count", "reliability_event_count", "safety_review_event_count"]].fillna(0)
    )

    joined = joined.merge(markets, on="market_id", how="left")

    summary = (
        joined.groupby(["market_id", "market_name", "trip_month"], as_index=False)
        .agg(
            total_trips=("trip_id", "nunique"),
            completed_trips=("completed_trip_flag", "sum"),
            cancelled_trips=("cancelled_trip_flag", "sum"),
            avg_wait_time_minutes=("wait_time_minutes", "mean"),
            avg_trip_duration_minutes=("trip_duration_minutes", "mean"),
            service_events=("service_event_count", "sum"),
            reliability_events=("reliability_event_count", "sum"),
            safety_review_events=("safety_review_event_count", "sum")
        )
    )

    summary["trip_completion_rate"] = (summary["completed_trips"] / summary["total_trips"]).round(4)
    summary["cancellation_rate"] = (summary["cancelled_trips"] / summary["total_trips"]).round(4)
    summary["service_events_per_1000_trips"] = (summary["service_events"] * 1000 / summary["total_trips"]).round(2)
    summary["reliability_events_per_1000_trips"] = (summary["reliability_events"] * 1000 / summary["total_trips"]).round(2)
    summary["safety_review_events_per_1000_trips"] = (summary["safety_review_events"] * 1000 / summary["total_trips"]).round(2)
    summary["avg_wait_time_minutes"] = summary["avg_wait_time_minutes"].round(2)
    summary["avg_trip_duration_minutes"] = summary["avg_trip_duration_minutes"].round(2)

    return summary.sort_values(["trip_month", "market_name"])


def create_reliability_trends(kpi_summary: pd.DataFrame) -> pd.DataFrame:
    trend = kpi_summary.copy()
    trend = trend.sort_values(["market_id", "trip_month"])

    trend["rolling_3_month_completion_rate"] = (
        trend.groupby("market_id")["trip_completion_rate"]
        .transform(lambda x: x.rolling(3, min_periods=1).mean())
        .round(4)
    )

    trend["rolling_3_month_reliability_events"] = (
        trend.groupby("market_id")["reliability_events_per_1000_trips"]
        .transform(lambda x: x.rolling(3, min_periods=1).mean())
        .round(2)
    )

    trend["previous_completion_rate"] = trend.groupby("market_id")["trip_completion_rate"].shift(1)
    trend["completion_rate_change"] = (trend["trip_completion_rate"] - trend["previous_completion_rate"]).round(4)

    def trend_label(change):
        if pd.isna(change):
            return "Baseline"
        if change >= 0.02:
            return "Improving"
        if change <= -0.02:
            return "Declining"
        return "Stable"

    trend["completion_trend_status"] = trend["completion_rate_change"].apply(trend_label)

    return trend


def create_incident_rate_output(kpi_summary: pd.DataFrame) -> pd.DataFrame:
    incident = kpi_summary[[
        "market_id",
        "market_name",
        "trip_month",
        "total_trips",
        "reliability_events_per_1000_trips",
        "safety_review_events_per_1000_trips"
    ]].copy()

    incident["overall_issue_rate_per_1000_trips"] = (
        incident["reliability_events_per_1000_trips"] + incident["safety_review_events_per_1000_trips"]
    ).round(2)

    incident["issue_rate_status"] = incident["overall_issue_rate_per_1000_trips"].apply(
        lambda x: "Needs Review" if x >= 90 else "Monitor" if x >= 60 else "Stable"
    )

    return incident.sort_values(["trip_month", "overall_issue_rate_per_1000_trips"], ascending=[True, False])


def main():
    trips, service, markets = load_data()

    kpi_summary = create_kpi_summary(trips, service, markets)
    reliability_trends = create_reliability_trends(kpi_summary)
    incident_rate = create_incident_rate_output(kpi_summary)

    kpi_summary.to_csv(OUTPUT_DIR / "kpi_summary_output.csv", index=False)
    reliability_trends.to_csv(OUTPUT_DIR / "reliability_trend_output.csv", index=False)
    incident_rate.to_csv(OUTPUT_DIR / "incident_rate_output.csv", index=False)

    print("Mobility BI analytics pipeline completed successfully.")
    print(kpi_summary.head(10).to_string(index=False))


if __name__ == "__main__":
    main()
