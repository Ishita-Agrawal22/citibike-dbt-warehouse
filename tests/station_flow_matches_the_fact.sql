-- Every departure and arrival at a New Jersey station must be counted once.
with mart as (
    select sum(departures) as departures, sum(arrivals) as arrivals
    from {{ ref('mart_station_flow') }}
),

fact as (
    select
        sum(case when start_station.area in ('Jersey City', 'Hoboken') then 1 else 0 end) as departures,
        sum(case when end_station.area in ('Jersey City', 'Hoboken') then 1 else 0 end) as arrivals
    from {{ ref('fct_rides') }} as rides
    inner join {{ ref('dim_station') }} as start_station on rides.start_station_key = start_station.station_key
    inner join {{ ref('dim_station') }} as end_station on rides.end_station_key = end_station.station_key
)

select mart.departures, fact.departures as fact_departures, mart.arrivals, fact.arrivals as fact_arrivals
from mart
cross join fact
where mart.departures <> fact.departures or mart.arrivals <> fact.arrivals
