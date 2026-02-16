-- UPLOADING DATA FROM A CSV FILE ON LOCL MACHINE
-- This is faster than using the table import wizard
-- Note: MySQL import blank strings instead of nulls
-- So the command will use '' , NULLIF and COALESCE instead of isNULL

SELECT 
    *
FROM
    portfolio2.nashvillehousing;
    
truncate table portfolio2.nashvillehousing;
LOAD DATA LOCAL INFILE 'C:/Users/Administrator/Downloads/SQL Project 2/Nashville Housing Data for Data Cleaning.csv'
INTO TABLE portfolio2.nashvillehousing
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

-- #EDA


describe portfolio2.nashvillehousing;

SELECT 
    COUNT(*) AS total_rows
FROM
    portfolio2.nashvillehousing;

SELECT 
    COUNT(DISTINCT UniqueID) AS unique_rows
FROM
    portfolio2.nashvillehousing;

-- Change SaleDate column dtype to date not string
-- The format of the string is "Month Day, Year"
-- Update the SaleDate Column to store the new format

SELECT 
    SaleDate, STR_TO_DATE(SaleDate, '%M %e, %Y') AS New_SaleDate
FROM
    portfolio2.nashvillehousing;

ALTER table portfolio2.nashvillehousing
ADD column New_SaleDate date;

SET SQL_SAFE_UPDATES = 0;

UPDATE portfolio2.nashvillehousing 
SET 
    New_SaleDate = STR_TO_DATE(SaleDate, '%M %e, %Y');

SET SQL_SAFE_UPDATES = 1;

SELECT 
    SaleDate, New_SaleDate
FROM
    portfolio2.nashvillehousing;

-- Check for Nulls or empty rows in the Property Address

SELECT 
    *
FROM
    portfolio2.nashvillehousing
WHERE
    PropertyAddress = '';

-- Populate PropertyAddress based on PercelID
-- Using a self-join with a filter

SELECT 
    *
FROM
    portfolio2.nashvillehousing
ORDER BY ParcelID;

-- This checks if a.PropertyAddress is an empty string (''). If it is empty, NULLIF() returns NULL.

SELECT 
    a.ParcelID,
    a.PropertyAddress,
    b.ParcelID,
    b.PropertyAddress,
    COALESCE(NULLIF(a.PropertyAddress, ''),
            b.PropertyAddress)
FROM
    portfolio2.nashvillehousing a
        JOIN
    portfolio2.nashvillehousing b ON a.ParcelID = b.ParcelID
        AND a.UniqueID != b.UniqueID
WHERE
    a.PropertyAddress = ''
        OR a.PropertyAddress IS NULL;
 

UPDATE portfolio2.nashvillehousing a
        JOIN
    portfolio2.nashvillehousing b ON a.ParcelID = b.ParcelID
        AND a.UniqueID != b.UniqueID 
SET 
    a.PropertyAddress = COALESCE(NULLIF(a.PropertyAddress, ''),
            b.PropertyAddress)
WHERE
    a.PropertyAddress = '';

-- SPLIT PropertyAddress and OwnerAddress into individual columns- (Address, City, State) 

SELECT 
    PropertyAddress,
    SUBSTRING_INDEX(PropertyAddress, ',', 1) AS Address,
    SUBSTRING_INDEX(PropertyAddress, ',', - 1) AS AddressCity
FROM
    portfolio2.nashvillehousing;

ALTER table portfolio2.nashvillehousing
ADD column PropertySplitAddress nvarchar(255),
ADD column PropertSplitCity nvarchar(255);

UPDATE portfolio2.nashvillehousing 
SET 
    PropertySplitAddress = SUBSTRING_INDEX(PropertyAddress, ',', 1),
    PropertSplitCity = SUBSTRING_INDEX(PropertyAddress, ',', - 1);

SELECT 
    OwnerAddress,
    SUBSTRING_INDEX(OwnerAddress, ',', 1) AS OwnerStreetAddress,
    SUBSTRING_INDEX(SUBSTRING_INDEX(OwnerAddress, ',', 2),
            ',',
            - 1) AS OwnerCity,
    SUBSTRING_INDEX(OwnerAddress, ',', - 1) AS OwnerState
FROM
    portfolio2.nashvillehousing;
 
ALTER TABLE portfolio2.nashvillehousing
  ADD COLUMN OwnerStreetAddress NVARCHAR(255),
  ADD COLUMN OwnerCity NVARCHAR(255),
  ADD COLUMN OwnerState NVARCHAR(255);
  
UPDATE portfolio2.nashvillehousing 
SET 
    OwnerStreetAddress = SUBSTRING_INDEX(OwnerAddress, ',', 1),
    OwnerCity = SUBSTRING_INDEX(SUBSTRING_INDEX(OwnerAddress, ',', 2),
            ',',
            - 1),
    OwnerState = SUBSTRING_INDEX(OwnerAddress, ',', - 1);

-- CLEAN the SoldAsVacant Column
-- Standardize responses Y,N to Yes and No respectively

SELECT DISTINCT
    (SoldAsVacant), COUNT(SoldAsVacant)
FROM
    portfolio2.nashvillehousing
GROUP BY SoldAsVacant
ORDER BY COUNT(SoldAsVacant) ASC;

SELECT 
    SoldAsVacant,
    CASE
        WHEN SoldAsVacant = 'Y' THEN 'Yes'
        WHEN SoldAsVacant = 'N' THEN 'No'
        ELSE SoldAsVacant
    END
FROM
    portfolio2.nashvillehousing;

UPDATE portfolio2.nashvillehousing 
SET 
    SoldAsVacant = CASE
        WHEN SoldAsVacant = 'Y' THEN 'Yes'
        WHEN SoldAsVacant = 'N' THEN 'No'
        ELSE SoldAsVacant
    END
    
-- REMOVE DUPLICATES

WITH RowNUMCTE AS(
SELECT *, ROW_NUMBER() OVER (
PARTITION BY ParcelID, PropertyAddress, SalePrice, New_SaleDate, LegalReference ORDER BY UniqueID) row_num
FROM portfolio2.nashvillehousing 
order by ParcelID
) 
SELECT *
FROM RowNUMCTE
WHERE row_num>1

SET SQL_SAFE_UPDATES = 0;


DELETE t1 FROM portfolio2.nashvillehousing t1
        JOIN
    portfolio2.nashvillehousing t2 ON t1.ParcelID = t2.ParcelID
        AND t1.PropertyAddress = t2.PropertyAddress
        AND t1.SalePrice = t2.SalePrice
        AND t1.New_SaleDate = t2.New_SaleDate
        AND t1.LegalReference = t2.LegalReference
        AND t1.UniqueID > t2.UniqueID;
 
SELECT ROW_COUNT();

 
 







