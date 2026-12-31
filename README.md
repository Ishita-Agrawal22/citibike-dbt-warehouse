# Citi Bike data warehouse with dbt

A tested star schema built with dbt from 70 months of Citi Bike trip files for Jersey City and Hoboken: 5.5 million rides, February 2021 to November 2026. This is a personal portfolio project on public data. It is not client or employer work.

**[Browse the live dbt docs](https://ishita-agrawal22.github.io/citibike-dbt-warehouse/)**

**The question:** how is bike use changing, and which stations keep running short of bikes?

## Findings

1. **Electric bikes took over.** They made 13% of rides in 2023, 59% in 2024 and 64% in 2025.
2. **Growth has stalled.** The 12 months to November 2026 had 987,265 rides, 2.2% fewer than the 12 months before.
3. **Oakland Ave loses the most bikes.** Over those 12 months 7,341 rides left the station and 5,443 arrived, a gap of about 5 bikes a day that has to be refilled. McGinley Square is next, at about 3 a day.

## Model

```mermaid
erDiagram
    dim_date ||--o{ fct_rides : "start_date"
    dim_station ||--o{ fct_rides : "start_station_key"
    dim_station ||--o{ fct_rides : "end_station_key"
    fct_rides {
        string ride_id PK
        date start_date FK
        string start_station_key FK
        string end_station_key FK
        string bike_type
        string rider_type
        timestamp started_at
        timestamp ended_at
        float duration_minutes
    }
    dim_station {
        string station_key PK
        string station_id
        string station_name "Type 2"
        string area "Type 1"
        float lat "Type 1"
        float lng "Type 1"
        date valid_from
        date valid_to
        boolean is_current
    }
    dim_date {
        date date_day PK
        date month_start
        int year_number
        int month_number
        boolean is_weekend
    }
```

Two data marts sit on top: `mart_monthly_rides` for the trend and `mart_station_flow` for bikes arriving and leaving per station.

### Lineage

```mermaid
flowchart LR
    raw[(raw.rides)] --> stg_rides
    stg_rides --> stg_station_days --> dim_station
    stg_rides --> fct_rides
    dim_station --> fct_rides
    fct_rides --> mart_monthly_rides
    fct_rides --> mart_station_flow
    dim_station --> mart_station_flow
    dim_date --> mart_monthly_rides
    dim_date --> mart_station_flow
```

The [dbt docs site](https://ishita-agrawal22.github.io/citibike-dbt-warehouse/) has the full interactive version, with the columns, tests and SQL of every model. It is rebuilt and published after the checks pass on `main`.

### Station history (SCD Type 2)

The source has no change log, only the station name printed on each ride. 17 stations were renamed in this period. For example, JC075 was "Monmouth and 6th" until 14 January 2025 and "Monmouth & 6th" from the next day. `dim_station` keeps both versions with their dates, and each ride joins to the name in force that day.

- History is rebuilt from the files with window functions rather than a dbt snapshot. The full history is already in the source, so a rebuild always gives the same result.
- Four more stations looked renamed, but only because the source had written a tab as the characters `\t` inside the name. Staging cleans these, and a test stops them from creating false versions.
- Coordinates vary slightly from ride to ride, so they are Type 1: the latest day's average overwrites the old value.

## Checks before release

GitHub Actions runs these on every push to `main`, every pull request, and monthly when a new source file is due.

| Check | What it stops |
|---|---|
| Schema drift check in `load.py` | A source file with missing or new columns. It is tested on the real January 2021 file, the last one in the old format. |
| Enforced dbt contracts on the fact and dimensions | A model change that renames, drops or retypes a published column |
| 32 dbt data tests | Duplicate or missing keys, broken relationships, unexpected categories, overlapping station versions, and totals that do not match the source |
| 9 loader tests with pytest | Errors in file naming, text ids and blank values |

## Run it

Needs Python 3.13 and about 200 MB of downloads.

```bash
pip install -r requirements.txt
python load.py
dbt build
dbt docs generate && dbt docs serve
```

The warehouse is a local DuckDB file, `citibike.duckdb`. A BigQuery target is prepared but not yet run; see [docs/bigquery.md](docs/bigquery.md).

## Limits

- The files hold rides that start in New Jersey, so a bike ridden in from New York is not counted as an arrival.
- 22,328 rides have no end station and are not counted as an arrival anywhere, so some of each station's loss is unrecorded returns.
- 113 rides end before they start. They are kept, with an empty duration.
- Averages leave out 5,446 rides longer than a day, which are most likely bikes that were not docked properly.

## Data

[Citi Bike trip data](https://citibikenyc.com/system-data), published under the [NYCBS data use policy](https://citibikenyc.com/data-sharing-policy). The files are downloaded when the project runs and are not stored in this repository.
