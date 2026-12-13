/*
===================================================================================
Stored Procedure : Load Silver Layer (Bronze -> Silver)
===================================================================================
Script Purpose:
        This stored procedure handles the ETL (Extract, Transform, Load) process
        to transfer data from the 'bronze' schema into the 'silver' schema.

Actions Performed:
        - Clears existing records from Silver tables using TRUNCATE.
        - Transfers transformed and cleaned data from Bronze tables into Silver
          tables using INSERT statements.

Parameters:
        None.

        This stored procedure does not require any input parameters
        and does not return any values.

Usage Example:
        EXEC silver.load_silver;
===================================================================================
*/

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
	DECLARE  @start_time DATETIME, @end_time DATETIME, @batch_start_time DATETIME, @batch_end_time DATETIME ;
	BEGIN TRY
		SET @batch_start_time = GETDATE();
		PRINT '=============================================='
		PRINT 'Loading Silver Layer'
		PRINT '=============================================='

		PRINT '=============================================='
		PRINT 'Loading CRM Tables'
		PRINT '=============================================='

		SET @start_time = GETDATE();
		
		-- Insert data into table  silver.crm_custm_info table
		PRINT 'Truncating Table: silver.crm_custm_info';
		Truncate Table  silver.crm_custm_info;
		PRINT '>>Insert data into : silver.crm_custm_info'
		INSERT INTO silver.crm_custm_info (
			cst_id				,
			cst_key				,
			cst_firstname		,
			cst_lastname		,
			cst_material_status ,
			cst_gndr			,
			cst_create_date
			)
		SELECT
			cst_id,
			cst_key,
			TRIM(cst_firstname) AS cst_firstname,
			TRIM(cst_lastname)  AS cst_lastname,
			CASE
				WHEN UPPER(TRIM(cst_material_status)) = 'S' THEN 'Single'
				WHEN UPPER(TRIM(cst_material_status)) = 'M' THEN 'Married'
				ELSE 'n/a'		
			END cst_material_status,
			CASE 
				WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'Female'
				WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'Male'
				ELSE 'n/a'
			END cst_gndr,
			cst_create_date
		FROM (
			SELECT 
				*,
				ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
			FROM bronze.crm_custm_info
			WHERE cst_id IS NOT NULL
		)t WHERE flag_last = 1
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(Second, @start_time, @end_time) AS NVARCHAR) +' seconds';
		PRINT '-----------------';
		
		SET @start_time = GETDATE();
		-- Insert Data into table silver.crm_prod_info table
		PRINT 'Truncating Table: silver.crm_prod_info'
		Truncate Table  silver.crm_prod_info;
		PRINT '>>Insert data into :  silver.crm_prod_info'
		INSERT INTO silver.crm_prod_info (
			prd_id,
			cat_id,
			prd_key,
			prd_nm,
			prd_cost,
			prd_line,
			prd_start_dt,
			prd_end_dt
		)

		SELECT 
			prd_id			,
			REPLACE(SUBSTRING(prd_key, 1, 5), '-' , '_') AS cat_id,  -- Extract Category ID
			SUBSTRING(prd_key, 7,LEN(prd_key)) AS prd_key,			 -- Extract Product	 ID
			prd_nm			,
			ISNULL(prd_cost, 0) AS prd_cost,
			CASE	UPPER(TRIM(prd_line)) 
				WHEN 'M' THEN 'Mountain'
				WHEN 'R' THEN 'Road'
				WHEN 'S' THEN 'Other Sales'
				WHEN 'T' THEN 'Touring'
				ELSE 'n/a'
			END AS prd_line,		-- Map Product line codes to descriptive values
 			CAST(prd_start_dt AS DATE) AS prd_start_dt	,
			CAST(
				LEAD(prd_start_dt) OVER (PARTITION BY prd_key ORDER BY prd_start_dt) -1
				AS DATE
			)  AS prd_end_dt_-- Calculate end date one day before the start next date
		FROM bronze.crm_prod_info
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(Second, @start_time, @end_time) AS NVARCHAR) +' seconds';
		PRINT '-----------------';

		SET @start_time = GETDATE();
		-- Insert Data into table silver.crm_sales_details table
		PRINT 'Truncating Table: silver.crm_sales_details'
		Truncate Table  silver.crm_sales_details;
		PRINT '>>Insert data into :  silver.crm_sales_details'
		INSERT INTO silver.crm_sales_details 
		(
			sls_ord_num,
			sls_prd_key,
			sls_cust_id,
			sls_order_dt,
			sls_ship_dt,
			sls_due_dt,
			sls_sales,
			sls_quantity,
			sls_price
		)

		SELECT 
			sls_ord_num,
			sls_prd_key,
			sls_cust_id,
			CASE 
				WHEN sls_order_dt = 0 OR LEN(sls_order_dt) != 8 THEN NULL
				ELSE CAST(CAST(sls_order_dt AS VARCHAR)AS DATE)
			END AS 	sls_order_dt,
			CASE 
				WHEN sls_ship_dt = 0 OR LEN(sls_ship_dt) != 8 THEN NULL
				ELSE CAST(CAST(sls_ship_dt AS VARCHAR)AS DATE)
			END AS 	sls_ship_dt,
			CASE 
				WHEN sls_due_dt = 0 OR LEN(sls_due_dt) != 8 THEN NULL
				ELSE CAST(CAST(sls_due_dt AS VARCHAR)AS DATE)
			END AS 	sls_due_dt,
			CASE 
				WHEN sls_sales IS NULL OR sls_sales <=0 OR
					sls_sales != sls_quantity * ABS(sls_price)
					THEN sls_quantity * ABS(sls_price)
				ELSE sls_sales
			END AS sls_sales,   -- Recalculate sales if original value is missing or incorrect 
			sls_quantity,
			CASE 
				WHEN sls_price IS NULL OR sls_price <=0 
					THEN sls_sales / NULLIF(sls_quantity,0)
				ELSE sls_price   -- Derive price if original value is invalid
			END AS sls_price
		FROM bronze.crm_sales_details
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(Second, @start_time, @end_time) AS NVARCHAR) +' seconds';
		PRINT '-----------------';
		
		PRINT '=============================================='
		PRINT 'Loading ERP Tables'
		PRINT '=============================================='

		SET @start_time = GETDATE();
		--Insert the data into table silver.erp_cust_az12
		PRINT 'Truncating Table: silver.erp_cust_az12'
		Truncate Table  silver.erp_cust_az12;
		PRINT '>>Insert data into :  silver.erp_cust_az12'
		INSERT INTO silver.erp_cust_az12(cid, bdate, gen)

		SELECT 
			CASE 
				WHEN cid LIKE 'NAS%' THEN SUBSTRING(cid, 4, len(cid) )
				ELSE cid
			END AS cid,
			CASE	
				WHEN bdate > GETDATE() THEN NULL
				ELSE bdate
			END AS bdate,   -- Set the future birthdays to Null
			CASE 
				WHEN  UPPER(TRIM(gen)) IN ('F', 'Female') THEN 'Female'
				WHEN  UPPER(TRIM(gen)) IN ('M', 'Male' ) THEN 'Male'
				ELSE 'n/a'
			END AS gen      -- Normalize gender values and handle unknown cases
		FROM bronze.erp_cust_az12
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(Second, @start_time, @end_time) AS NVARCHAR) +' seconds';
		PRINT '-----------------';

		SET @start_time = GETDATE();
		-- Insert the data into table silver.erp_loco_a101
		PRINT 'Truncating Table: silver.erp_loc_a101'
		Truncate Table  silver.erp_loc_a101;
		PRINT '>>Insert data into :  silver.erp_loc_a101'
		INSERT INTO silver.erp_loc_a101 (cid,cntry)
		SELECT DISTINCT
			REPLACE(cid, '-', '') AS cid,
			CASE
				WHEN TRIM(cntry) = 'DE' THEN 'Germany'
				WHEN TRIM(cntry) In ('US' , 'USA' ) THEN 'United States'
				WHEN TRIM(cntry) = '' OR cntry IS NULL THEN 'n/a'
				ELSE TRIM(cntry)
			END AS cntry   -- Normalized and Handled missing or Blank country codes 
		FROM bronze.erp_loc_a101
		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(Second, @start_time, @end_time) AS NVARCHAR) +' seconds';
		PRINT '-----------------';

		SET @start_time = GETDATE();
		-- Insert the data to silver.erp_px_cat_g1v2
		PRINT 'Truncating Table: silver.erp_px_cat_g1v2'
		Truncate Table  silver.erp_px_cat_g1v2;
		PRINT '>>Insert data into :  silver.erp_px_cat_g1v2'

		INSERT INTO silver.erp_px_cat_g1v2(id,cat,subcat,maintenance)

		SELECT 
			id,
			cat,
			subcat,
			maintenance
		FROM bronze.erp_px_cat_g1v2

		SET @end_time = GETDATE();
		PRINT '>> Load Duration: ' + CAST(DATEDIFF(Second, @start_time, @end_time) AS NVARCHAR) +' seconds';
		PRINT '-----------------';

		SET @batch_end_time = GETDATE();
		PRINT '=============================================='
		PRINT 'Loading Silver Layer is Completed';
		PRINT '>> Loading Duration of Silver Layer: ' + CAST(DATEDIFF(Second, @batch_start_time, @batch_end_time) AS NVARCHAR) + ' seconds';
		PRINT '=============================================='
		
		END TRY
	BEGIN CATCH
		PRINT '==============================================='
		PRINT 'ERROR OCCURED DURING LOADING Silver LAYER'
		PRINT 'Error Message' + ERROR_MESSAGE();
		PRINT 'Error Message' + CAST(ERROR_NUMBER() AS NVARCHAR);
		PRINT 'Error Message' + CAST(ERROR_STATE() AS NVARCHAR);
		PRINT '==============================================='
	END CATCH 
END 
