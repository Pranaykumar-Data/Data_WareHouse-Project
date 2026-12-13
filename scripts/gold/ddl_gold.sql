/*
===================================================================================
DDL Script : Create Gold Views
===================================================================================
Script Purpose:
        This script creates the Fact and Dimension views within the Gold Layer
        of the data warehouse, following the Star Schema structure.

        Each view combines data from the Silver Layer to provide clean,
        enriched, and business-ready datasets for analytical purposes.

Views Created:
        - gold.fact_sales
        - gold.dim_products
        - gold.dim_customers

Usage:
        - These views can be queried directly for data analysis and reporting.
        - The Fact and Dimension views serve as the foundation for business
          intelligence and analytical operations.
===================================================================================
*/


-- ============================================================================
-- 1. Fact View: gold.fact_sales
-- Description:
-- This view contains sales transaction details and connects sales records
-- with the corresponding product and customer dimension tables.
-- ============================================================================

CREATE VIEW gold.fact_sales AS
SELECT
    sd.sls_ord_num          AS order_number,
    pr.product_key,
    cu.customer_key,
    sd.sls_order_dt         AS order_date,
    sd.sls_ship_dt          AS shipping_date,
    sd.sls_due_dt           AS due_date,
    sd.sls_sales            AS sales_amount,
    sd.sls_quantity         AS quanity,
    sd.sls_price            AS price

FROM silver.crm_sales_details sd

LEFT JOIN gold.dim_products pr
    ON sd.sls_prd_key = pr.product_number

LEFT JOIN gold.dim_customers cu
    ON sd.sls_cust_id = cu.customer_id;



-- ============================================================================
-- 2. Dimension View: gold.dim_products
-- Description:
-- This view provides product-related information by combining CRM product
-- details with ERP product category information.
-- It generates a unique product key for analytical purposes.
-- ============================================================================

CREATE VIEW gold.dim_products AS
SELECT
    ROW_NUMBER() OVER (ORDER BY pn.prd_start_dt, pn.prd_key) AS product_key,
    pn.prd_id                  AS product_id,
    pn.prd_key                 AS product_number,
    pn.prd_nm                  AS product_name,
    pn.cat_id                  AS category_id,
    pc.cat                     AS category,
    pc.subcat                  AS subcategory,
    pc.maintenance,
    pn.prd_cost                AS cost,
    pn.prd_line                AS product_line,
    pn.prd_start_dt            AS start_date

FROM silver.crm_prod_info pn

LEFT JOIN silver.erp_px_cat_g1v2 pc
    ON pn.cat_id = pc.id

WHERE prd_end_dt IS NULL;
-- Filter out historical product records



-- ============================================================================
-- 3. Dimension View: gold.dim_customers
-- Description:
-- This view provides customer-related information by combining CRM customer
-- details with ERP customer birthdate, gender, and location information.
-- It generates a unique customer key for analytical purposes.
-- ============================================================================

CREATE VIEW gold.dim_customers AS
SELECT
    ROW_NUMBER() OVER (ORDER BY cst_id) AS customer_key,
    ci.cst_id                  AS customer_id,
    ci.cst_key                 AS customer_number,
    ci.cst_firstname           AS first_name,
    ci.cst_lastname            AS last_name,
    la.cntry                   AS country,
    ci.cst_marital_status      AS marital_status,

    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
        -- CRM is the master source for gender information
        ELSE COALESCE(ca.gen, 'n/a')
    END                        AS gender,

    ca.bdate                   AS birthdate,
    ci.cst_create_date         AS create_date

FROM silver.crm_custm_info ci

LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid

LEFT JOIN silver.erp_loc_a101 la
    ON ci.cst_key = la.cid;
