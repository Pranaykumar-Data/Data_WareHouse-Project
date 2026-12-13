/*
===================================================================================
Data Quality Checks : Silver Layer
===================================================================================
Script Purpose:
        This script performs multiple data quality checks to ensure data accuracy,
        consistency, and standardization across all tables in the 'silver' schema.

Checks Performed:
        - Identifies NULL values and duplicate primary keys.
        - Detects unwanted spaces in string columns.
        - Validates data standardization and consistency.
        - Checks for invalid date ranges and date sequences.
        - Verifies consistency between related columns.
        - Validates sales, quantity, and price calculations.

Usage Notes:
        - Execute these checks after loading data into the Silver Layer.
        - Review the query results and investigate any identified issues.
        - Resolve detected discrepancies to maintain data quality.

Note:
        These queries are intended for data validation and testing.
        They do not modify the existing table records.
===================================================================================
*/


-- ============================================================================
-- 1. Check Table: silver.crm_custm_info
-- ============================================================================

-- Check for NULL Values or Duplicate Primary Keys
-- Expected Result: No Results

SELECT
    cst_id,
    COUNT(*)
FROM silver.crm_custm_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;


-- Check for Unwanted Spaces
-- Expected Result: No Results

SELECT
    cst_firstname
FROM silver.crm_custm_info
WHERE cst_firstname != TRIM(cst_firstname);


-- Data Standardization and Consistency

SELECT DISTINCT
    cst_gndr
FROM silver.crm_custm_info;


-- Final Check

SELECT
    *
FROM silver.crm_custm_info;



-- ============================================================================
-- 2. Check Table: silver.crm_prod_info
-- ============================================================================

-- Check for NULL Values or Duplicate Primary Keys
-- Expected Result: No Results

SELECT
    prd_id,
    COUNT(*)
FROM silver.crm_prod_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;


-- Check for Unwanted Spaces
-- Expected Result: No Results

SELECT
    prd_nm
FROM silver.crm_prod_info
WHERE prd_nm != TRIM(prd_nm);


-- Check for NULL or Negative Numbers
-- Expected Result: No Results

SELECT
    prd_cost
FROM silver.crm_prod_info
WHERE prd_cost < 0
   OR prd_cost IS NULL;


-- Data Standardization and Consistency

SELECT DISTINCT
    prd_line
FROM silver.crm_prod_info;


-- Check for Invalid Date Orders
-- Expected Result: No Results

SELECT
    *
FROM silver.crm_prod_info
WHERE prd_end_dt < prd_start_dt;


-- Final Check

SELECT
    *
FROM silver.crm_prod_info;



-- ============================================================================
-- 3. Check Table: silver.crm_sales_details
-- ============================================================================

-- Check for Invalid Dates

SELECT
    NULLIF(sls_order_dt, 0) AS sls_order_dt
FROM silver.crm_sales_details
WHERE sls_order_dt <= 0
   OR LEN(CONVERT(VARCHAR(8), sls_order_dt)) != 8
   OR sls_order_dt > 20500101
   OR sls_order_dt < 19900101;


-- Check for Invalid Date Orders
-- Order Date Should Not Be Greater Than Ship Date or Due Date

SELECT
    *
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;


-- Check Data Consistency Between Sales, Quantity, and Price
-- Expected Calculation: Sales = Quantity * Price
-- Values Must Not Be NULL, Zero, or Negative

SELECT DISTINCT
    sls_sales,
    sls_quantity,
    sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_price IS NULL
   OR sls_quantity IS NULL
   OR sls_sales <= 0
   OR sls_price <= 0
   OR sls_quantity <= 0
ORDER BY
    sls_sales,
    sls_price,
    sls_quantity;


-- Testing Query: Validate Sales and Price Correction Logic

SELECT DISTINCT
    sls_sales AS old_sls_sales,
    sls_quantity,
    sls_price AS old_sls_price,

    CASE
        WHEN sls_sales IS NULL
          OR sls_sales <= 0
          OR sls_sales != sls_quantity * ABS(sls_price)
        THEN sls_quantity * ABS(sls_price)
        ELSE sls_sales
    END AS sls_sales,

    CASE
        WHEN sls_price IS NULL OR sls_price <= 0
        THEN sls_sales / NULLIF(sls_quantity, 0)
        ELSE sls_price
    END AS sls_price

FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_price IS NULL
   OR sls_quantity IS NULL
   OR sls_sales <= 0
   OR sls_price <= 0
   OR sls_quantity <= 0;


-- Final Check

SELECT
    *
FROM silver.crm_sales_details;



-- ============================================================================
-- 4. Check Table: silver.erp_loc_a101
-- ============================================================================

-- Testing the Table and Customer ID Standardization

SELECT DISTINCT
    REPLACE(cid, '-', '') AS cid,
    cntry
FROM silver.erp_loc_a101;


-- Data Standardization and Consistency: Country Names

SELECT DISTINCT
    cntry AS old_cntry,

    CASE
        WHEN TRIM(cntry) = 'DE' THEN 'Germany'
        WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
        WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
        ELSE TRIM(cntry)
    END AS cntry

FROM silver.erp_loc_a101;


-- Final Check

SELECT
    *
FROM silver.erp_loc_a101;



-- ============================================================================
-- 5. Check Table: silver.erp_cust_az12
-- ============================================================================

-- Identify Out-of-Range Birth Dates

SELECT DISTINCT
    bdate
FROM silver.erp_cust_az12
WHERE bdate < '1900-01-01'
   OR bdate > GETDATE();


-- Data Standardization and Consistency: Gender

SELECT DISTINCT
    gen,

    CASE UPPER(TRIM(gen))
        WHEN 'F' THEN 'Female'
        WHEN 'M' THEN 'Male'
        WHEN 'FEMALE' THEN 'Female'
        WHEN 'MALE' THEN 'Male'
        ELSE 'n/a'
    END AS gen

FROM silver.erp_cust_az12;


-- Final Check

SELECT
    *
FROM silver.erp_cust_az12;



-- ============================================================================
-- 6. Check Table: silver.erp_px_cat_g1v2
-- ============================================================================

-- Check for Unwanted Spaces
-- Expected Result: No Results

SELECT
    *
FROM silver.erp_px_cat_g1v2
WHERE cat != TRIM(cat)
   OR subcat != TRIM(subcat)
   OR maintenance != TRIM(maintenance);


-- Data Standardization and Consistency: Maintenance

SELECT DISTINCT
    -- cat,
    -- subcat,
    maintenance
FROM silver.erp_px_cat_g1v2;


-- Final Check

SELECT
    *
FROM silver.erp_px_cat_g1v2;


-- ============================================================================
-- END OF SILVER LAYER DATA QUALITY CHECKS
-- ============================================================================
