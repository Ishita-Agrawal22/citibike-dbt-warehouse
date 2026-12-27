-- Type 2 on station_name: a rename closes the old row and opens a new one.
-- Type 1 on area and coordinates: the latest values overwrite every version.
with named as (
    select
        station_id,
        station_name,
        use_date,
        lag(station_name) over (partition by station_id order by use_date) as previous_name
    from {{ ref('stg_station_days') }}
),

versions as (
    select
        station_id,
        station_name,
        use_date as valid_from,
        lead(use_date) over (partition by station_id order by use_date) as valid_to
    from named
    where previous_name is null or previous_name <> station_name
),

latest as (
    select station_id, lat, lng
    from (
        select
            *,
            row_number() over (partition by station_id order by use_date desc) as day_rank
        from {{ ref('stg_station_days') }}
    ) as days
    where day_rank = 1
)

select
    {{ dbt.hash("versions.station_id || '|' || cast(versions.valid_from as " ~ dbt.type_string() ~ ")") }} as station_key,
    versions.station_id,
    versions.station_name,
    case
        when versions.station_id like 'JC%' and versions.station_id <> 'JCSYS' then 'Jersey City'
        when versions.station_id like 'HB%' then 'Hoboken'
        when versions.station_id like '____.__' then 'New York City'
        else 'Depot or test'
    end as area,
    latest.lat,
    latest.lng,
    versions.valid_from,
    coalesce(versions.valid_to, cast('9999-12-31' as date)) as valid_to,
    versions.valid_to is null as is_current
from versions
inner join latest on versions.station_id = latest.station_id

union all

select
    'unknown',
    'unknown',
    'No station recorded',
    'Unknown',
    cast(null as {{ dbt.type_float() }}),
    cast(null as {{ dbt.type_float() }}),
    cast('1900-01-01' as date),
    cast('9999-12-31' as date),
    true
