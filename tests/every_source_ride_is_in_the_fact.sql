select source_rides, fact_rides
from (
    select
        (select count(distinct ride_id) from {{ source('raw', 'rides') }}) as source_rides,
        (select count(*) from {{ ref('fct_rides') }}) as fact_rides
) as totals
where source_rides <> fact_rides
