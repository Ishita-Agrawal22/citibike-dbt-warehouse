-- some names carry the two characters "\t" (a tab that was escaped at the source) or a double space
{% set clean_name = "replace(replace(trim({0}), chr(92) || 't', ' '), '  ', ' ')" %}

with ranked as (
    select
        *,
        -- rides that cross midnight at month end can be published in both monthly files
        row_number() over (partition by ride_id order by source_month desc) as copy_number
    from {{ source('raw', 'rides') }}
)

select
    ride_id,
    rideable_type as bike_type,
    member_casual as rider_type,
    cast(started_at as {{ dbt.type_timestamp() }}) as started_at,
    cast(ended_at as {{ dbt.type_timestamp() }}) as ended_at,
    start_station_id,
    {{ clean_name.format('start_station_name') }} as start_station_name,
    end_station_id,
    {{ clean_name.format('end_station_name') }} as end_station_name,
    cast(start_lat as {{ dbt.type_float() }}) as start_lat,
    cast(start_lng as {{ dbt.type_float() }}) as start_lng,
    cast(end_lat as {{ dbt.type_float() }}) as end_lat,
    cast(end_lng as {{ dbt.type_float() }}) as end_lng
from ranked
where copy_number = 1
