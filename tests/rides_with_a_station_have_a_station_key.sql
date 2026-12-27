-- A station id in the source must resolve to a station version, never to "unknown".
select rides.ride_id
from {{ ref('fct_rides') }} as rides
inner join {{ ref('stg_rides') }} as source_rides on rides.ride_id = source_rides.ride_id
where (source_rides.start_station_id is not null and rides.start_station_key = 'unknown')
    or (source_rides.end_station_id is not null and rides.end_station_key = 'unknown')
