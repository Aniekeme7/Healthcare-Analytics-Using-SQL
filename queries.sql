-- ==========================
-- PROJECT OBJECTIVES
-- ==========================

--OBJECTIVE 1: ENCOUNTERS OVERVIEW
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

-- OBJECTIVE 3: PATIENT BEHAVIOR ANALYSIS

-- a. How many unique patients were admitted each quarter over time?
SELECT 
	DATE_PART('year', start) AS Year, 
	DATE_PART('quarter', start) as Quarter,
	COUNT(DISTINCT(patient))
FROM encounters
GROUP BY Year, Quarter;

-- b. How many patients were readmitted within 30 days of a previous encounter?
WITH CTE AS (
SELECT
	patient,
	start,
	stop,
	LEAD(start) OVER(PARTITION BY patient ORDER BY start asc) AS Next_admission
FROM encounters
)

SELECT COUNT(DISTINCT(patient)) AS readmissions
FROM CTE 
WHERE Next_admission::DATE - stop::DATE < 30;

-- c. Which patients had the most readmissions?
WITH CTE AS (
SELECT
	patient,
	start,
	stop,
	LEAD(start) OVER(PARTITION BY patient ORDER BY start asc) AS Next_admission
FROM encounters
)

SELECT 
	patient, 
	COUNT(*) as Num_of_readmissions
FROM CTE 
WHERE Next_admission::DATE - stop::DATE < 30
GROUP BY patient
ORDER BY Num_of_readmissions DESC;

-- ===========================================
-- INSIGHTS
-- ===========================================
/*
1.	ENCOUNTERS OVERVIEW
- The hospital encounters show a yearly variation with 2014 having the highest number of encounters at a total of 3888, followed by 
2021 with a total of 3456. The variation points to a fluctuation in demand of health services per year or a period of population 
growth.
- The ambulatory and outpatient encounter class make up the larger proportion of total encounters. They are the major contributors 
to the workload of the hospital. The emergency and inpatient encounters are much fewer, yet they are critical and thus they require 
more specialized care and resources.
- The hospital has over 95% same day encounters while only about 4% extend over 24hours. Same day encounters have little cost 
implications for the hospital while encounters that last over 24hours are more complex, require more resources and costs the 
hospital more.

2. COSTS & COVERAGE
- A high proportion of patients have zero payer coverage (48.71%). This negatively impacts the hospital through revenue loss, 
financial risk and hence, limited revenue for expansion.
- In this hospital, there are more frequent low-cost procedures and they account for the workload of the hospital. However, the 
high-cost procedures are less frequent yet they require more resources which results in rising claim costs and even complex insurance
reimbursements.
- The claim costs vary for each payer and this may be due to number of patients under each payer, reimbursement rates, case severity,
readmission rates, procedure type and coverage limits.

3. PATIENT BEHAVIOUR ANALYSIS
- A total of 771 patients were readmitted. This reveals a gap in the care provided during previous admission, challenges during the 
discharge process or inefficient follow-up interventions.
- A few patients have been readmitted more than 200 times over the years. Such patients present with high risk for complications 
which have high-cost implications. The hospital will focus on these patients due to the combination of high clinical risk and 
high-cost implications.
*/

-- =================================
-- RECOMMENDATIONS
-- =================================
/*
1. More staff and operational support should be provided for the ambulatory and outpatient units to ensure efficiency despite 
increasing patient visits.
2. Protocols and structures must be placed to check avoidable extended stays. Also, existing processes and workflows must be reviewed
to identify inefficiencies and delays.
3. To reduce encounters with zero payer coverage, insurance verification and eligibility checks must be done. Also, financial 
counselling should be offered to patients without coverage.
4. Payment agreements with payers must be reviewed to identify those who are underpaying and whose reimbursement contracts need to 
be renegotiated.
5. Proper structure must be set up for recently discharged patients to prioritize them for follow up, post-discharge care and 
medication adherence checks.
6. Patients with high readmission rates must be prioritized through individualized care plans.
7. Quarterly and yearly trends must be used to proactively plan for increase in demand for healthcare services while preventing 
increased readmission rate. These plans include adequate staffing and increased bed availability in the hospital during peak periods.
*/



