{% docs __overview__ %}
# Olist Brazilian E-Commerce Analytics Warehouse (dbt Core v1.12)

Welcome to the interactive **dbt Docs** catalog for the **Olist E-Commerce** analytics project, built step by step inside **Rosetta DBT Studio** on **DuckDB (dev)** and **Databricks Free Edition (prod)**.

### Architecture Layers
- **Raw Sources (`raw.*`):** 8 untouched Olist CSV tables (**1,544,319 rows**), monitored with dbt v1.12 `source freshness`.
- **Staging (`staging.*`):** 8 clean 1-to-1 SQL views (standard `_at` timestamps, `_brl` NUMERIC(12,2) money, 52.6x zip-code deduplication).
- **Seeds (`seeds.*`):** 71 Portuguese-to-English product categories + 27 Brazilian states mapped to 5 IBGE regions.
- **Intermediate (`intermediate.*`):** Fan-out-proof payment pivoting (`int_order_payments_pivoted`, 1 row per `order_id`).
- **Marts (`marts.*`):** Business-ready star schema (`dim_customers`, `dim_products`, `dim_sellers`, `fct_orders`, `fct_order_items`).
{% enddocs %}

{% docs order_status %}
Normalized lowercase lifecycle status of an Olist marketplace order:

| Status | Meaning |
|---|---|
| `created` | Checkout initiated by customer |
| `approved` | Payment cleared by gateway |
| `invoiced` | Seller issued Brazilian fiscal invoice (NF-e) |
| `processing` | Seller packing item for carrier pickup |
| `shipped` | Handed off to logistics carrier |
| `delivered` | Confirmed received by customer |
| `canceled` | Order canceled prior to fulfillment |
| `unavailable` | Item out of stock after checkout |
{% enddocs %}

{% docs customer_identity %}
**Critical Olist Identity Distinction:**
- `customer_id` is generated **per order** (99,441 distinct values — never use for repeat-buyer rate!).
- `customer_unique_id` identifies the **true human shopper** (96,096 distinct people, revealing 3,345 repeat orders).
{% enddocs %}

{% docs payment_fanout %}
Pivoted order-level payment breakdown collapsing **103,886 raw payment rows** down to **99,440 unique orders** (1 row per `order_id`).
Eliminates the +4,446 split-checkout fan-out trap where shoppers combine credit cards and vouchers on a single order.
{% enddocs %}
