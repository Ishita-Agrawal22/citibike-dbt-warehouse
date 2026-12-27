select
    rides.ride_id,
    cast(rides.started_at as date) as start_date,
    coalesce(start_station.station_key, 'unknown') as start_station_key,
    coalesce(end_station.station_key, 'unknown') as end_station_key,
    rides.bike_type,
    rides.rider_type,
    rides.started_at,
    rides.ended_at,
    -- the source has a few rides that end before they start; their duration is unknown
    case
        when rides.ended_at >= rides.started_at
            then cast({{ dbt.datediff('rides.started_at', 'rides.ended_at', 'second') }} / 60.0 as {{ dbt.type_float() }})
    end as duration_minutes
from {{ ref('stg_rides') }} as rides
left join {{ ref('dim_station') }} as start_station
    on rides.start_station_id = start_station.station_id
    and cast(rides.started_at as date) >= start_station.valid_from
    and cast(rides.started_at as date) < start_station.valid_to
left join {{ ref('dim_station') }} as end_station
    on rides.end_station_id = end_station.station_id
    and cast(rides.ended_at as date) >= end_station.valid_from
    and cast(rides.ended_at as date) < end_station.valid_to
