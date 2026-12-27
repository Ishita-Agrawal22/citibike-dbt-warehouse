with days as (
    {{ dbt.date_spine('day', "cast('2021-01-01' as date)", "cast('2031-01-01' as date)") }}
)

select
    cast(date_day as date) as date_day,
    cast({{ dbt.date_trunc('month', 'date_day') }} as date) as month_start,
    cast(extract(year from date_day) as {{ dbt.type_int() }}) as year_number,
    cast(extract(month from date_day) as {{ dbt.type_int() }}) as month_number,
    -- 1970-01-04 was a Sunday, so 0 is Sunday and 6 is Saturday in every database
    cast(mod({{ dbt.datediff("cast('1970-01-04' as date)", "cast(date_day as date)", 'day') }}, 7) in (0, 6) as boolean) as is_weekend
from days
