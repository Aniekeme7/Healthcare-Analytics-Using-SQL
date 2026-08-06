# Healthcare Analytics Using SQL | Patient Encounters, Costs & Readmissions

## 📑Table of Contents
- [Project Overview](#project-overview)
- [Tools & Technologies](#tools--technologies)
- [Dataset Overview](#dataset-overview)
- [Project Objectives](#project-objectives)
- [Key SQL Techniques](#key-sql-techniques)
- [Key Insights](#key-insights)
- [Recommendations](#recommendations)
- [Dataset Source](#dataset-source)
- [How to Run the Project](#how-to-run-the-project)
----
### 📰Project Overview
This project analyzes hospital encounter, patient, procedure, and payer data using SQL to uncover valuable insights on utilization patterns, cost drivers, coverage, and patient readmission patterns. 
All analysis is performed entirely in SQL, showcasing advanced querying, aggregation, and window functions.

---
### 🛠️Tools & Technologies
- **SQL (PostgreSQL)**: Data extraction, aggregation, and analysis  
- **Advanced SQL Techniques**: Conditional aggregation (`CASE WHEN`), joins, subqueries and date arithmetic

----
### 🧾Dataset Overview
The dataset consists of 4 tables:
- **Payers**: This provides information about insurance payers and health coverage.
- **Patients**: This provides information about the demographic and personal information of patients.
- **Encounters**: This provides information about the records of hospital visits, arrival and departure time of patients, encounter class, and costs.
- **Procedures**: This provides information about procedures performed during encounters, with their base costs and reasons.
----

### 🎯Project Objectives
**Encounters Overview** 
- To determine total encounters per year
- To analyze distribution of encounters by encounter type
- To determine percentage of encounters with duration over and under 24 hours

**Cost & Coverage** 
- To identify visits with zero payer coverage
- To find the top procedures by frequency and cost
- To calculate average total claim costs per payer.

**Patient Behavior Analysis**
- To evaluate total patient admissions
- To evaluate the admission trend across all quarters of each year
- To determine the average length of stay for all encounters
- To evaluate the average length of stay across encounter class.
----

### 🧠Key SQL Techniques
**1. Data Aggregation: `COUNT(), SUM(), AVG()`**
   
  Top 10 most frequent procedures performed and the average base cost for each
```SQL
SELECT 
	description, 
	COUNT(*) AS procedure_Frequency, 
	ROUND(AVG(base_cost), 2) AS Avg_base_count
FROM procedures
GROUP BY description
ORDER BY procedure_Frequency DESC
LIMIT 10;
```

**2. Conditional Aggregation: `CASE WHEN` for percentages and categories**
   
   Percentage of encounters with zero payer coverage
```SQL
SELECT 
	SUM(CASE WHEN payer_coverage = 0.00 THEN 1 ELSE 0 END) AS zero_coverage,
	ROUND(SUM(CASE WHEN payer_coverage = 0.00 THEN 1 ELSE 0 END)::NUMERIC/COUNT(*) * 100, 2) AS zer_pct_coverage
FROM encounters;
```

**3. Date & Time Calculations: `DATE_PART()`, `EXTRACT(EPOCH FROM ...)`**

   Total number of unique patients per quarter
 ```SQL
  SELECT 
    DATE_PART('year', start) AS Year, 
    DATE_PART('quarter', start) as Quarter,
    COUNT(DISTINCT(patient))
 FROM encounters
 GROUP BY Year, Quarter;
```
  Total number of encounters with duration under 24hours vs encounters with duration over 24hours
```SQL
SELECT
	SUM(CASE WHEN ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) < 24 THEN 1 ELSE 0 END) as Under_24hours,
	SUM(CASE WHEN ROUND(EXTRACT(EPOCH FROM (stop - start))/3600, 2) >= 24 THEN 1 ELSE 0 END) as Over_24hours
FROM encounters
```

**4. Subqueries: `FROM` subquery**

   Average length of stay for each encounter class
```SQL
SELECT e.encounterclass, ROUND(AVG(Duration_Days) * 24, 2) as avg_duration_hours
FROM 
	(SELECT start, stop, ROUND(EXTRACT(EPOCH FROM (stop - start))/86400, 0) AS Duration_Days
	FROM encounters) as sub
JOIN encounters e
ON sub.start = e.start
GROUP BY e.encounterclass
ORDER BY avg_duration_hours DESC
```

**5. Joins: `LEFT JOIN` to connect encounters table with payers table**

Average Claim Cost for all encounters per payer
```SQL
SELECT
	p.name,
	ROUND(AVG(e.total_claim_cost),2) AS Avg_total_claim_cost
from encounters e
LEFT JOIN payers p
ON e.payer = p.id
GROUP BY p.name
ORDER BY Avg_total_claim_cost DESC;
```

**6. Grouping & Ordering: `GROUP BY`, `ORDER BY`**

Total encounters for each year
```SQL
SELECT DATE_PART('year', start) AS year, COUNT(*)
FROM encounters
GROUP BY year
ORDER BY year;
```
----
### 🔍Key Insights
1.	**ENCOUNTERS OVERVIEW**
-	The hospital encounters show a yearly variation with 2014 having the highest number of encounters at a total of 3888, followed by 2021 with a total of 3456.
	The variation points to a fluctuation in demand of health services per year or a period of population growth.
-	 The ambulatory and outpatient encounter class make up the larger proportion of total encounters. They are the major contributors to the workload of the hospital.
  The emergency and inpatient encounters are much fewer, yet they are critical and thus they require more specialized care and resources.
-	The hospital has over 95% same day encounters while only about 4% extend over 24hours. Same day encounters have little cost implications for the hospital while encounters that last over 24hours are more
  complex, require more resources and costs the hospital more.

2.	**COSTS & COVERAGE**
-	A high proportion of patients have zero payer coverage (48.71%). This negatively impacts the hospital through revenue loss, financial risk and hence, limited revenue for expansion.
-	In this hospital, there are more frequent low-cost procedures and they account for the workload of the hospital. However, the high-cost procedures are less frequent yet they require more resources which
  results in rising claim costs and even complex insurance reimbursements.
-	The claim costs vary for each payer and this may be due to number of patients under each payer, reimbursement rates, case severity, readmission rates, procedure type and coverage limits.

3.	**PATIENT BEHAVIOUR ANALYSIS**
-	The total number of admissions is 1,135. The count of admissions is restricted to the inpatient encounter class because that is the only group of patients
 with sufficient data to prove they were admitted. Other variables such as length of stay and encounter class are not a reliable metric for admission.
-	The average length of stay in the hospital for all encounters is 6.65 hours. This tracks because a higher proportion of encounters last for less than 24hours.
-	The length of stay varies by encounter class with the inpatient class having the longest duration as expected with 31.33hours. The average length of stay for the ambulatory, outpatient and emergency class are 8.69hours, 5.52hours and 0.82hours respectively. 
For the wellness and urgent care class, the average length of stay is approximately 0 hours. This is because such encounters lasted for between 1 to 3 hours, which after it is being rounded up, results in 0 hours.
----

### 💡Recommendations

1.	More staff and operational support should be provided for the ambulatory and outpatient units to ensure efficiency despite increasing patient visits.
2.	Protocols and structures must be placed to check avoidable extended stays. Also, existing processes and workflows must be reviewed to identify inefficiencies and delays.
3.	To reduce encounters with zero payer coverage, insurance verification and eligibility checks must be done. Also, financial counselling should be offered to patients without coverage.
4.	Payment agreements with payers must be reviewed to identify those who are underpaying and whose reimbursement contracts need to be renegotiated.
5.	Proper structure must be set up for recently discharged patients to prioritize them for follow up, post-discharge care and medication adherence checks.
6.	Patients with high readmission rates must be prioritized through individualized care plans.
7.	Quarterly and yearly trends must be used to proactively plan for increase in demand for healthcare services while preventing increased readmission rate.
   These plans include adequate staffing and increased bed availability in the hospital during peak periods.
----
### 📁Dataset Source
  [Download dataset here](https://mavenanalytics.io/data-playground/hospital-patient-records)

----
### ▶️How to Run the Project
 - Run 'schema.sql' to create tables
 - Run 'queries.sql' for analysis
  
