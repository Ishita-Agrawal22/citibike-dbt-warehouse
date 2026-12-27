select station_id
from {{ ref('dim_station') }}
group by station_id
having sum(case when is_current then 1 else 0 end) <> 1
