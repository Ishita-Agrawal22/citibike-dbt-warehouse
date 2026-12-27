-- Each version must end exactly where the next begins, and end after it starts.
select *
from (
    select
        station_id,
        valid_from,
        valid_to,
        lead(valid_from) over (partition by station_id order by valid_from) as next_valid_from
    from {{ ref('dim_station') }}
) as versions
where valid_to <= valid_from
    or (next_valid_from is not null and valid_to <> next_valid_from)
