/*
===================================================================================
Data Quality Checks : Gold Layer
===================================================================================
Script Purpose:
        This script performs data quality checks on the Gold Layer views to
        ensure data consistency, accuracy, and integrity across dimension
        and fact views.

Checks Performed:
        - Identifies duplicate customer records.
        - Validates gender consistency between CRM and ERP sources.
        - Checks for duplicate product records.
        - Verifies product information and logical column organization.
        - Validates foreign key relationships between Fact and Dimension views.
        - Performs final checks on Gold Layer views.

Views Checked:
        - gold.dim_customers
        - gold.dim_products
        - gold.fact_sales

Usage Notes:
        - Execute these checks after creating the Gold Layer views.
        - Investigate any duplicate records or inconsistencies identified.
        - Ensure foreign key relationships are maintained between Fact
          and Dimension views.
===================================================================================
*/


-- ============================================================================
-- 1. Check Dimension View: gold.dim_customers
-- ============================================================================

-- Check for Duplicate Customer Records
-- Expected Result: No Results

SELECT
    cst_id,
    COUNT(*)
FROM
(
    SELECT
        ci.cst_id,
        ci.cst_key,
        ci.cst_firstname,
        ci.cst_lastname,
        ci.cst_marital_status,
        ci.cst_gndr,
        ci.cst_create_date,
        ca.bdate,
        ca.gen,
        la.cntry

    FROM silver.crm_custm_info ci

    LEFT JOIN silver.erp_cust_az12 ca
        ON ci.cst_key = ca.cid

    LEFT JOIN silver.erp_loc_a101 la
        ON ci.cst_key = la.cid

) t
GROUP BY cst_id
HAVING COUNT(*) > 1;


-- Check Gender Consistency Between CRM and ERP Sources

SELECT DISTINCT
    ci.cst_gndr,
    ca.gen

FROM silver.crm_custm_info ci

LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid

LEFT JOIN silver.erp_loc_a101 la
    ON ci.cst_key = la.cid;


-- Testing Query: Apply Gender Standardization Logic
-- CRM Is Considered the Master Source for Gender Information

SELECT DISTINCT
    ci.cst_gndr,
    ca.gen,

    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
        ELSE COALESCE(ca.gen, 'n/a')
    END AS new_gen

FROM silver.crm_custm_info ci

LEFT JOIN silver.erp_cust_az12 ca
    ON ci.cst_key = ca.cid

LEFT JOIN silver.erp_loc_a101 la
    ON ci.cst_key = la.cid;


-- Final Check: Customer Dimension View
-- Check All Records

-- SELECT *
-- FROM gold.dim_customers;


-- Check a Sample Column: Gender

SELECT DISTINCT
    gender
FROM gold.dim_customers;



-- ============================================================================
-- 2. Check Dimension View: gold.dim_products
-- ============================================================================

-- Check for Duplicate Product Records
-- Expected Result: No Results

SELECT
    prd_key,
    COUNT(*)

FROM
(
    SELECT
        pn.prd_id,
        pn.prd_key,
        pn.prd_nm,
        pn.prd_cost,
        pn.prd_line,
        pn.prd_start_dt,
        pc.cat,
        pc.subcat,
        pc.maintenance

    FROM silver.crm_prod_info pn

    LEFT JOIN silver.erp_px_cat_g1v2 pc
        ON pn.cat_id = pc.id

    WHERE pn.prd_end_dt IS NULL
    -- Filter out historical product records

) t

GROUP BY prd_key
HAVING COUNT(*) > 1;


-- Check Product Information and Organize Columns into Logical Groups

SELECT
    pn.prd_id,
    pn.prd_key,
    pn.prd_nm,
    pn.cat_id,
    pc.cat,
    pc.subcat,
    pc.maintenance,
    pn.prd_cost,
    pn.prd_line,
    pn.prd_start_dt

FROM silver.crm_prod_info pn

LEFT JOIN silver.erp_px_cat_g1v2 pc
    ON pn.cat_id = pc.id

WHERE pn.prd_end_dt IS NULL;
-- Filter out historical product records


-- Final Check: Product Dimension View

SELECT
    *
FROM gold.dim_products;



-- ============================================================================
-- 3. Check Fact View: gold.fact_sales
-- ============================================================================

-- Foreign Key Integrity Check
-- Verify Relationships Between Fact and Dimension Views
-- Expected Result: No Results
-- Every Sales Record Should Have a Matching Customer and Product.

SELECT
    f.*,
    c.customer_key AS matched_customer_key,
    p.product_key AS matched_product_key

FROM gold.fact_sales f

LEFT JOIN gold.dim_customers c
    ON c.customer_key = f.customer_key

LEFT JOIN gold.dim_products p
    ON p.product_key = f.product_key

WHERE c.customer_key IS NULL
   OR p.product_key IS NULL;


-- Final Check: Sales Fact View

SELECT
    *
FROM gold.fact_sales;



-- ============================================================================
-- END OF GOLD LAYER DATA QUALITY CHECKS
-- ============================================================================
