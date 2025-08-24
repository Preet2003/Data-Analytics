-- Data Cleaning

SELECT * FROM layoffs;

-- STEP 1. REMOVE DUPLICATES
-- STEP 2. STANDARDIZE THE DATA
-- STEP 3. NULL VALUES OR BLANK VALUES
-- STEP 4. REMOVE ANY COLUMNS

-- IT CAN BE DANGEROUS TO DIRECTLY ALTER THE RAW DATA THAT MAY BE IMPORTED FROM A FILE, SO WE CREATE STAGING DATASET

CREATE TABLE layoffs_staging LIKE layoffs;

SELECT * FROM layoffs_staging;

INSERT layoffs_staging
SELECT * FROM layoffs;

-- //////////////////////////////////////////////////////////REMOVE DUPLICATES////////////////////////////////////////////////

-- 1. GIVE ROW NUMBER TO EVERY ROW => USE CTE => date is a keyword in sql so written in ``
-- 2. DIRECT DELETE FROM A CTE NOT POSSIBLE
-- 3. CREATE A NEW TABLE FROM CTE
-- 4. DELETE DUPLICATE ROWS FROM THAT TABLE

with dup_values_cte as (
select *, 
row_number() 
over(
partition by company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, country, funds_raised_millions
) as row_num
from layoffs_staging
)

select * from dup_values_cte where row_num > 1;

CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT into layoffs_staging2
select *, 
row_number() 
over(
partition by company, location, industry, total_laid_off, percentage_laid_off, `date`, stage, country, funds_raised_millions
) as row_num
from layoffs_staging;

select * from layoffs_staging2;

delete from layoffs_staging2 where row_num > 1;

select * from layoffs_staging2;

-- //////////////////////////////////////////////////////////STANDARDIZING DATA////////////////////////////////////////////////

-- 1. removes extra spaces
-- 2. make data consistent

update layoffs_staging2
set company = trim(company);

-- 3. industry => different names for similar industry (crypto and crypto_currency) make them similar
-- similarly check for every column

update layoffs_staging2
set industry = 'Crypto'
where industry like 'Crypto%';

-- 4. country => somebody mistakenly written United States. instead of United States
update layoffs_staging2
set country = trim(trailing '.' from country)
where country like 'United States%';

select country from layoffs_staging2
where country like 'United States.';

-- 5. date is actually a string here in a specific format, we need to convert to the original date format

-- first convert string date to date format
-- then change its data type

update layoffs_staging2
set `date`= str_to_date(`date`, '%m/%d/%Y');

alter table layoffs_staging2
modify column `date` date;

select `date` from layoffs_staging2;

-- //////////////////////////////////////////////////////////REMOVING NULL VALUES////////////////////////////////////////////////

-- 1. some industry had values null and some were blank too => solution: populate data
-- to populate use values from other similar data or use other closer values

select * from layoffs_staging2
where industry is NULL
or industry = '';

select * from layoffs_staging2
where company like 'Bally%';

-- if multiple data for same company, with one industry blank and other not blank, replace blanks with non blanks
select * from layoffs_staging2 t1
join layoffs_staging2 t2 on t1.company = t2.company and t1.location = t2.location
where (t1.industry is null or t1.industry='' ) and t2.industry is not null;

-- set all blanks to null first
update layoffs_staging2
set industry = NULL where industry = '';

update layoffs_staging2 t1
join layoffs_staging2 t2 on t1.company = t2.company
set t1.industry = t2.industry
where t1.industry is null and t2.industry is not null;

-- bally's => we do not have another row to copy indsutry from. thus it remains null

-- //////////////////////////////////////////////////////////DELETING ROWS AND COLS////////////////////////////////////////////////

-- for companies where both total laid off and percentage laid off are null are of no use and we can delete that row

select * from layoffs_staging2 
where total_laid_off is NULL and percentage_laid_off is null;

delete from layoffs_staging2 
where total_laid_off is NULL and percentage_laid_off is null;

-- we do not need the row num column now, delete entire column

alter table layoffs_staging2
drop column row_num;

select * from layoffs_staging2;