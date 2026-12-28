-- Lesson 06: Staging SQL Model for Olist Orders (1-to-1 with raw.olist_orders_dataset)
-- Materialized as a VIEW in the staging schema (inherited from dbt_project.yml).
-- Golden staging rule: rename, cast types, light 1-to-1 cleanup — ZERO cross-table joins!

with source as (
    select * from {{ source('olist_raw', 'olist_orders_dataset') }}
),

cleaned as (
    select
        order_id,
        customer_id,
        lower(trim(order_status)) as order_status,
        cast(order_purchase_timestamp as timestamp) as order_purchased_at,
        cast(order_approved_at as timestamp) as order_approved_at,
        cast(order_delivered_carrier_date as timestamp) as delivered_to_carrier_at,
        cast(order_delivered_customer_date as timestamp) as delivered_to_customer_at,
        cast(order_estimated_delivery_date as timestamp) as estimated_delivery_at,
        case
            when order_delivered_customer_date is not null
             and cast(order_delivered_customer_date as timestamp) > cast(order_estimated_delivery_date as timestamp)
            then true
            else false
        end as is_late_delivery,
        {{ delivery_status_bucket('order_delivered_customer_date', 'order_estimated_delivery_date') }} as delivery_sla_bucket
    from source
)

select * from cleaned
