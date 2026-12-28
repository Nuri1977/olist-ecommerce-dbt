-- Lesson 07: Staging SQL Model for Brazilian Zip-Code Geolocation
-- Deduplicates 1,000,163 raw coordinate pings down to 1 clean row per 5-digit zip_code_prefix.
-- Portable ANSI SQL across DuckDB (dev) and Databricks Free Edition (prod).

with source as (
    select * from {{ source('olist_raw', 'olist_geolocation_dataset') }}
),

deduplicated as (
    select
        cast(geolocation_zip_code_prefix as varchar) as zip_code_prefix,
        round(avg(cast(geolocation_lat as double)), 6) as avg_latitude,
        round(avg(cast(geolocation_lng as double)), 6) as avg_longitude,
        min(lower(trim(geolocation_city))) as city,
        min(upper(trim(geolocation_state))) as state_code,
        count(*) as raw_coordinate_pings
    from source
    group by 1
)

select * from deduplicated
