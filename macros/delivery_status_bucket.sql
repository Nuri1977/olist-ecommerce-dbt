{# Lesson 13: Reusable Jinja Macro for Olist Delivery SLA Buckets
   Official docs (v1.12): https://docs.getdbt.com/docs/build/jinja-macros
   Works identically on DuckDB (dev) and Databricks SQL (prod). #}

{% macro delivery_status_bucket(delivered_col, estimated_col) %}
    case
        when {{ delivered_col }} is null then 'undelivered'
        when cast({{ delivered_col }} as timestamp) <= cast({{ estimated_col }} as timestamp) then 'on_time_or_early'
        when {{ dbt.datediff("cast(" ~ estimated_col ~ " as timestamp)", "cast(" ~ delivered_col ~ " as timestamp)", "day") }} <= 3 then 'late_1_to_3_days'
        when {{ dbt.datediff("cast(" ~ estimated_col ~ " as timestamp)", "cast(" ~ delivered_col ~ " as timestamp)", "day") }} <= 7 then 'late_4_to_7_days'
        else 'severely_late_8_plus_days'
    end
{% endmacro %}
