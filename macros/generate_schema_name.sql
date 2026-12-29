{# Lesson 20: Custom Schema Routing Macro (generate_schema_name)
   Official docs (v1.12): https://docs.getdbt.com/docs/build/custom-schemas
   - In prod (Databricks): writes clean schemas without prefix (staging, marts, snapshots).
   - In dev (DuckDB): prefixes with default_schema (main_staging, main_marts) to isolate dev work! #}

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- elif target.name == 'prod' -%}
        {{ custom_schema_name | trim }}
    {%- else -%}
        {{ default_schema }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
