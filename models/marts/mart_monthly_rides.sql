select
    dates.month_start,
    count(*) as rides,
    sum(case when rides.rider_type = 'member' then 1 else 0 end) as member_rides,
    sum(case when rides.bike_type = 'electric_bike' then 1 else 0 end) as electric_rides,
    -- rides over a day are almost always bikes not docked properly
    avg(case when rides.duration_minutes <= 1440 then rides.duration_minutes end) as avg_minutes
from {{ ref('fct_rides') }} as rides
inner join {{ ref('dim_date') }} as dates on rides.start_date = dates.date_day
group by dates.month_start
