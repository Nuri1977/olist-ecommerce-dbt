{# Lesson 13: Reusable Brazilian Real (BRL) Currency Macros
   Demonstrates default macro arguments and safe NUMERIC casting (zero float drift!). #}

{% macro brl_cents_to_decimal(column_name, scale=2) %}
    cast(round(cast({{ column_name }} as numeric(18, 4)) / 100.0, {{ scale }}) as numeric(12, {{ scale }}))
{% endmacro %}

{% macro brl_amount(column_name, scale=2) %}
    cast({{ column_name }} as numeric(12, {{ scale }}))
{% endmacro %}
