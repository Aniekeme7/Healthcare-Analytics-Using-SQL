-- Create payers table
CREATE TABLE payers (
    Id CHAR(36) PRIMARY KEY,
    NAME VARCHAR(100),
    ADDRESS VARCHAR(255),
    CITY VARCHAR(100),
    STATE_HEADQUARTERED CHAR(2),
    ZIP VARCHAR(10),
    PHONE VARCHAR(20)
);

-- Create patients table
CREATE TABLE patients (
    Id CHAR(36) PRIMARY KEY,
    BIRTHDATE DATE,
    DEATHDATE DATE,
    PREFIX VARCHAR(10),
    FIRST VARCHAR(100),
    LAST VARCHAR(100),
    SUFFIX VARCHAR(10),
    MAIDEN VARCHAR(100),
    MARITAL CHAR(1),
    RACE VARCHAR(50),
    ETHNICITY VARCHAR(50),
    GENDER CHAR(1),
    BIRTHPLACE VARCHAR(255),
    ADDRESS VARCHAR(255),
    CITY VARCHAR(100),
    STATE VARCHAR(100),
    COUNTY VARCHAR(100),
    ZIP VARCHAR(10),
    LAT DOUBLE PRECISION,
    LON DOUBLE PRECISION
);

-- Create procedures table
CREATE TABLE procedures (
    START TIMESTAMP,
    STOP TIMESTAMP,
    PATIENT CHAR(36),
    ENCOUNTER CHAR(36),
    CODE VARCHAR(20),
    DESCRIPTION VARCHAR(255),
    BASE_COST INT,
    REASONCODE VARCHAR(20),
    REASONDESCRIPTION VARCHAR(255)
);

-- Create encounters table
CREATE TABLE encounters (
  Id CHAR(36) PRIMARY KEY,
  START TIMESTAMPTZ NOT NULL,
  STOP TIMESTAMPTZ NOT NULL,
  PATIENT CHAR(36) NOT NULL,
  ORGANIZATION CHAR(36) NOT NULL,
  PAYER CHAR(36) NOT NULL,
  ENCOUNTERCLASS VARCHAR(50),
  CODE VARCHAR(20),
  DESCRIPTION VARCHAR(255),
  BASE_ENCOUNTER_COST DECIMAL(10,2),
  TOTAL_CLAIM_COST DECIMAL(10,2),
  PAYER_COVERAGE DECIMAL(10,2),
  REASONCODE VARCHAR(20),
  REASONDESCRIPTION VARCHAR(255)
);

-- OBJECTIVE 1: ENCOUNTERS OVERVIEW
SELECT *
FROM encounters

-- a. How many total encounters occurred each year?
SELECT DATE_PART('year', start) AS year, COUNT(*)
FROM encounters
GROUP BY year
ORDER BY year;

-- b. For each year, what percentage of all encounters belonged to each encounter class
-- (ambulatory, outpatient, wellness, urgent care, emergency, and inpatient)?

--For count of encounters in each encounter class per year
SELECT DATE_PART('year', start) AS year,
SUM(CASE WHEN encounterclass = 'ambulatory' THEN 1 ELSE 0 END) as ambulatory,
SUM(CASE WHEN encounterclass = 'outpatient' THEN 1 ELSE 0 END) as outpatient,
SUM(CASE WHEN encounterclass = 'wellness' THEN 1 ELSE 0 END) as wellness,
SUM(CASE WHEN encounterclass = 'urgentcare' THEN 1 ELSE 0 END) as urgent_care,
SUM(CASE WHEN encounterclass = 'emergency' THEN 1 ELSE 0 END) as emergency,
SUM(CASE WHEN encounterclass = 'inpatient' THEN 1 ELSE 0 END) as inpatient
FROM encounters
GROUP BY year
order by year;

--For percentage of encounters in each encounter class per year

SELECT 
    DATE_PART('year', start) AS year,
    round(SUM(CASE WHEN encounterclass = 'ambulatory' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS ambulatory,
    round(SUM(CASE WHEN encounterclass = 'outpatient' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS outpatient,
    round(SUM(CASE WHEN encounterclass = 'wellness' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS wellness,
    round(SUM(CASE WHEN encounterclass = 'urgentcare' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS urgent_care,
    round(SUM(CASE WHEN encounterclass = 'emergency' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS emergency,
    round(SUM(CASE WHEN encounterclass = 'inpatient' THEN 1 ELSE 0 END)::numeric / COUNT(*) * 100, 2) AS inpatient
FROM encounters
GROUP BY DATE_PART('year', start)
ORDER BY year;

-- c. What percentage of encounters were over 24 hours versus under 24 hours?

--First, find the difference between the start time and stop time of each encounter
SELECT start, stop, ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) as Duration
FROM  encounters

--To differentiate between encounters longer than 24hours from those under 24hours
SELECT
	SUM(CASE WHEN ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) < 24 THEN 1 ELSE 0 END) as Under_24hours,
	SUM(CASE WHEN ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) >= 24 THEN 1 ELSE 0 END) as Over_24hours
FROM encounters

--To produce the results in percentage
SELECT
	ROUND(SUM(CASE WHEN ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) < 24 THEN 1 ELSE 0 END)::NUMERIC/ COUNT(*) * 100, 2) as Under_24hours,
	ROUND(SUM(CASE WHEN ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) >= 24 THEN 1 ELSE 0 END)::NUMERIC/COUNT(*) * 100, 2) as Over_24hours
FROM encounters

-- OBJECTIVE 2: COST & COVERAGE INSIGHTS

-- a. How many encounters had zero payer coverage, and what percentage of total encounters does this represent?
SELECT COUNT(*)
FROM encounters
WHERE payer_coverage = 0
;

--For the percentage of such encounters
SELECT 
	SUM(CASE WHEN payer_coverage = 0.00 THEN 1 ELSE 0 END) AS zero_coverage,
	ROUND(SUM(CASE WHEN payer_coverage = 0.00 THEN 1 ELSE 0 END)::NUMERIC/COUNT(*) * 100, 2) AS zer_pct_coverage
FROM encounters;

-- b. What are the top 10 most frequent procedures performed and the average base cost for each?
SELECT *
FROM procedures;

SELECT 
	description, 
	COUNT(*) AS procedure_Frequency, 
	ROUND(AVG(base_cost), 2) AS Avg_base_count
FROM procedures
GROUP BY description
ORDER BY procedure_Frequency DESC
LIMIT 10;

-- c. What are the top 10 procedures with the highest average base cost and the number of times they were performed?
SELECT 
	description, 
	ROUND(AVG(base_cost), 2) AS Avg_base_count,
	COUNT(*) AS procedure_Frequency
FROM procedures
GROUP BY description
ORDER BY Avg_base_count DESC
LIMIT 10;

-- d. What is the average total claim cost for encounters, broken down by payer?
SELECT
	p.name,
	ROUND(AVG(e.total_claim_cost),2) AS Avg_total_claim_cost
from encounters e
LEFT JOIN payers p
ON e.payer = p.id
GROUP BY p.name
ORDER BY Avg_total_claim_cost DESC;

-- e. What is the total insurance coverage for each encounter class?
SELECT encounterclass, ROUND(SUM(payer_coverage),2) AS total_payer_coverage
FROM encounters
GROUP BY encounterclass
ORDER BY avg_payer_coverage DESC

-- OBJECTIVE 3: PATIENT BEHAVIOR ANALYSIS

-- a. What is the total number of admissions?
SELECT 
	COUNT(id) AS admission_count
FROM encounters
WHERE encounterclass = 'inpatient'

-- b. How many unique patients were admitted each quarter over time?
SELECT 
	DATE_PART('year', start) AS Year, 
	DATE_PART('quarter', start) as Quarter,
	COUNT(DISTINCT(patient))
FROM encounters
WHERE encounterclass = 'inpatient'
GROUP BY Year, Quarter;

-- c. What is the average length of stay?
	
SELECT ROUND(AVG(Duration_Days) * 24, 2) as avg_duration_hours
FROM 
	(SELECT start, stop, ROUND(EXTRACT(EPOCH FROM (stop - start))/86400, 0) AS Duration_Days
	FROM encounters)

-- d. How does average length of stay vary by encounter class?
SELECT e.encounterclass, ROUND(AVG(Duration_Days) * 24, 2) as avg_duration_hours
FROM 
	(SELECT start, stop, ROUND(EXTRACT(EPOCH FROM (stop - start))/86400, 0) AS Duration_Days
	FROM encounters) as sub
JOIN encounters e
ON sub.start = e.start
GROUP BY e.encounterclass
ORDER BY avg_duration_hours DESC





