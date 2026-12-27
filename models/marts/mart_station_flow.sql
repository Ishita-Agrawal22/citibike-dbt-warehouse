-- One row per New Jersey station per month. Renamed stations stay one station,
-- reported under their current name.
with movements as (
    select start_date as move_date, start_station_key as station_key, 1 as departures, 0 as arrivals
    from {{ ref('fct_rides') }}

    union all

    select cast(ended_at as date), end_station_key, 0, 1
    from {{ ref('fct_rides') }}
)

select
    dates.month_start,
    current_station.station_id,
    current_station.station_name,
    current_station.area,
    sum(movements.departures) as departures,
    sum(movements.arrivals) as arrivals,
    sum(movements.arrivals) - sum(movements.departures) as net_bikes
from movements
inner join {{ ref('dim_date') }} as dates on movements.move_date = dates.date_day
inner join {{ ref('dim_station') }} as station on movements.station_key = station.station_key
inner join {{ ref('dim_station') }} as current_station
    on station.station_id = current_station.station_id and current_station.is_current
where current_station.area in ('Jersey City', 'Hoboken')
group by
    dates.month_start,
    current_station.station_id,
    current_station.station_name,
    current_station.area
