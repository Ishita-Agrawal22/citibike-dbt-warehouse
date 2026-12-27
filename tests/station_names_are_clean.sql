-- A stray tab or double space would look like a rename and open a false Type 2 version.
select station_id, station_name
from {{ ref('dim_station') }}
where station_name like '%  %'
    or strpos(station_name, chr(92) || 't') > 0
    or strpos(station_name, chr(9)) > 0
    or station_name <> trim(station_name)
