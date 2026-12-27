-- The name and position each station was published with on each day it was used.
with station_uses as (
    select
        start_station_id as station_id,
        start_station_name as station_name,
        cast(started_at as date) as use_date,
        start_lat as lat,
        start_lng as lng
    from {{ ref('stg_rides') }}
    where start_station_id is not null

    union all

    select
        end_station_id,
        end_station_name,
        cast(ended_at as date),
        end_lat,
        end_lng
    from {{ ref('stg_rides') }}
    where end_station_id is not null
),

names as (
    select
        station_id,
        use_date,
        station_name,
        count(*) as uses,
        avg(lat) as lat,
        avg(lng) as lng
    from station_uses
    group by station_id, use_date, station_name
),

ranked as (
    select
        *,
        row_number() over (
            partition by station_id, use_date order by uses desc, station_name
        ) as name_rank
    from names
)

select station_id, use_date, station_name, uses, lat, lng
from ranked
where name_rank = 1
