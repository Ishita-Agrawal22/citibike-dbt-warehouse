{% docs __overview__ %}

# Citi Bike data warehouse

A star schema built with dbt from public Citi Bike trip files for Jersey City and Hoboken, from February 2021 onwards.

**Where to start**

- [fct_rides](#!/model/model.citibike.fct_rides): one row per ride
- [dim_station](#!/model/model.citibike.dim_station): stations, with every name each one has had (SCD Type 2)
- [dim_date](#!/model/model.citibike.dim_date): one row per calendar day
- [mart_monthly_rides](#!/model/model.citibike.mart_monthly_rides): the monthly trend
- [mart_station_flow](#!/model/model.citibike.mart_station_flow): bikes arriving at and leaving each station

Each model page shows its columns, tests and SQL. The round button at the bottom right opens the lineage graph.

Findings, design notes and limits are in the [project README](https://github.com/Ishita-Agrawal22/citibike-dbt-warehouse).

{% enddocs %}
