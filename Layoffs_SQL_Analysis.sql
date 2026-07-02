CREATE DATABASE layoffs_project;
USE layoffs_project;

-- Data Cleaning
USE layoffs_project;
-- Step 1: View the Structure
DESCRIBE layoffs;

-- Step 2: Add id Column
ALTER TABLE layoffs
ADD COLUMN id INT AUTO_INCREMENT PRIMARY KEY;

-- Step 3: Preview the Raw Data
SELECT * FROM layoffs LIMIT 10;

-- step 4. Remove exact duplicates
SET SQL_SAFE_UPDATES = 0;

DELETE FROM layoffs
WHERE id NOT IN (
    SELECT * FROM (
        SELECT MIN(id)
        FROM layoffs
        GROUP BY company, location, industry, total_laid_off, percentage_laid_off, date, stage, country, funds_raised_millions
    ) AS temp
);

-- Step 5: Clean whitespace and inconsistent capitalization
UPDATE layoffs
SET 
    company = TRIM(company),
    location = TRIM(location),
    industry = TRIM(industry),
    stage = TRIM(stage),
    country = TRIM(country);
    
    UPDATE layoffs
SET 
    company = LOWER(company),
    industry = LOWER(industry),
    stage = LOWER(stage),
    country = LOWER(country);
    
    
    -- Step 6: Handle Null Values
-- Replace empty or NULL industry values
UPDATE layoffs
SET industry = 'Unknown'
WHERE industry IS NULL OR industry = '';

-- Replace empty or NULL stage values
UPDATE layoffs
SET stage = 'UNKNOWN'
WHERE stage IS NULL OR stage = '';

-- Replace NULLs in funds_raised_millions with 0
UPDATE layoffs
SET funds_raised_millions = 0
WHERE funds_raised_millions IS NULL;


        -- Step 7: Add a new column for year and month of layoff 
-- Populate year and month from the `date` column

DESCRIBE layoffs;
UPDATE layoffs
SET 
    layoff_year = YEAR(date),
    layoff_month = MONTH(date);
    
-- Fixing for Incorrect DateTime
-- Checking the format of your dates:
SELECT DISTINCT date 
FROM layoffs
WHERE STR_TO_DATE(date, '%Y-%m-%d') IS NULL;


-- Fixing the date format
-- Adding a new column to store the correct date
ALTER TABLE layoffs ADD COLUMN parsed_date DATE;

-- Convert the date string into a proper MySQL date
UPDATE layoffs
SET parsed_date = STR_TO_DATE(date, '%m/%d/%Y')
WHERE STR_TO_DATE(date, '%m/%d/%Y') IS NOT NULL;

-- Fill in year and month from the parsed date
UPDATE layoffs
SET 
  layoff_year = YEAR(parsed_date),
  layoff_month = MONTH(parsed_date)
WHERE parsed_date IS NOT NULL;

ALTER TABLE layoffs DROP COLUMN date;
ALTER TABLE layoffs CHANGE parsed_date date DATE;

ALTER TABLE layoffs DROP COLUMN date;
ALTER TABLE layoffs CHANGE parsed_date date DATE;

-- step 8: Creating a Cleaned Final Table
CREATE TABLE layoffs_cleaned AS
SELECT * FROM layoffs;



-- EDA 
-- Total layoffs

SELECT SUM(total_laid_off) AS total_layoffs
FROM layoffs_cleaned;

-- Result: 134,310
-- What it means: A total of 134,310 employees were laid off across all companies and industries in the dataset.
-- Interpretation:This number gives us a high-level view of the overall impact. 
-- It shows that layoffs were significant across the board, and sets the stage for deeper analysis, like which industries or companies contributed most to this figure.

SELECT industry, SUM(total_laid_off) AS total
FROM layoffs_cleaned
GROUP BY industry
ORDER BY total DESC;

SELECT 
  industry, 
  SUM(IFNULL(total_laid_off, 0)) AS total
FROM layoffs_cleaned
GROUP BY industry
ORDER BY total DESC;

-- Total Layoffs by Industry
-- Top Results: Other: 28,767 layoffs
-- Consumer: 16,518 layoffs
-- least results: Energy 0 layoffs
-- Interpretation: Consumer-related industries were among the most affected, while energy had no reported layoffs.


-- Top 10 Companies With Most Layoffs
SELECT company, SUM(total_laid_off) AS total
FROM layoffs_cleaned
GROUP BY company
ORDER BY total DESC
LIMIT 10;

--  Result:
-- Google: 12,000
-- Microsoft: 10,000
-- Ericsson: 8,500
-- Interpretation: Big tech companies like Google and Microsoft had the highest layoffs, likely due to cost-cutting and overhiring during rapid growth periods.


-- Layoffs Over Time (Year + Month)
SELECT 
  layoff_year,
  layoff_month,
  SUM(total_laid_off) AS total
FROM layoffs_cleaned
GROUP BY layoff_year, layoff_month
ORDER BY layoff_year, layoff_month;

-- Result:
-- January 2023 had the highest layoffs: 84,714
-- Interpretation: Layoffs peaked in Jan 2023, showing a major wave of job cuts early that year—likely part of post-pandemic restructuring in big tech.


-- Create a layoff_date Column (for smoother trends later)
ALTER TABLE layoffs_cleaned
ADD COLUMN layoff_date DATE;

UPDATE layoffs_cleaned
SET layoff_date = STR_TO_DATE(CONCAT(layoff_year, '-', layoff_month, '-01'), '%Y-%m-%d');

-- Check layoff trends using layoff_date
SELECT layoff_date, SUM(total_laid_off) AS total
FROM layoffs_cleaned
GROUP BY layoff_date
ORDER BY layoff_date;

-- Result: Each layoff_date (like 2023-01-01) now has its total layoffs ready for timeline analysis 
-- Interpretation: Layoffs can now be tracked over time using a proper date field. This helps when building visualizations or spotting trends month by month.

-- Check Layoffs by Country
SELECT country, SUM(total_laid_off) AS total
FROM layoffs_cleaned
GROUP BY country
ORDER BY total DESC;

SELECT 
  country, 
  SUM(IFNULL(total_laid_off, 0)) AS total
FROM layoffs_cleaned
GROUP BY country
ORDER BY total DESC;


-- Top Results: United States: 93,410 layoffs
-- Sweden: 9,100 layoffs
-- Interpretation:The United States had the vast majority of layoffs in this dataset, likely because most of the tracked companies are based there. Some countries had companies listed but no reported layoffs. 

SELECT * FROM layoffs_cleaned;

   -- =========================================
-- Final Insights
-- =========================================

-- 1. A total of 134,310 employees were laid off.
-- 2. Consumer-related industries experienced some of the highest layoffs.
-- 3. Google, Microsoft, and Ericsson recorded the largest layoffs.
-- 4. January 2023 experienced the highest number of layoffs.
-- 5. The United States accounted for the majority of layoffs in the dataset.
-- 6. The analysis demonstrates how SQL can be used for data cleaning,
--    transformation, and exploratory data analysis to uncover business insights. 