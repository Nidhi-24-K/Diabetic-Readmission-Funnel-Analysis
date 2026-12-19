# Funnel Analysis of Diabetic Patient and 30 day Readmissions.

> **Data notice:** This portfolio project uses de-identified hospital encounter records from the UCI Machine Learning Repository. The data covers 1999–2008. Findings reflect observational associations and do not establish causation or constitute an official clinical quality audit.

## Executive Summary

Using PostgreSQL and Power BI, I analyzed **99,340 eligible diabetic inpatient encounters** representing **69,987 unique patients** to identify care-funnel drop-offs and cohorts with elevated 30-day readmission rates.

The overall readmission rate was **11.39%**. Only **16.95%** of encounters had a recorded inpatient HbA1c result. Tested encounters had a **9.94%** readmission rate, compared with **11.69%** for untested encounters. Encounters with 2+ prior inpatient visits had a **22.02%** rate, while rehab/long-term care discharges had a **24.21%** rate.

Based on the findings, I recommend that hospital quality teams
1. Tier transitional-care outreach around **`2+ Prior Visits`** patients first - a group generating **27.5%** of all readmissions from **14.2%** of stays.
2. Replace generic transfer checklists with **sub-ID–specific post-acute warm handoffs** for `Inpatient Rehab` (`ID 22`), `SNF` (`ID 3`), and `Psychiatric Transfer` (`ID 28`) discharges.
3. Pilot targeted **EHR HbA1c order prompts** and **discharge pharmacist review** on `Circulatory` and `Respiratory` wards, which account for **43.1%** of all 30-day readmissions yet test HbA1c only **17.6% - 17.8%** of the time.

### Snapshot of results

| Metric | Result | Context |
|---|---:|---|
| Eligible encounters | **99,340** | 69,987 unique patients |
| HbA1c testing rate | **16.95%** | 16,834 recorded results |
| 30-day readmission rate | **11.39%** | 11,314 readmissions |
| Tested vs. untested readmission | **9.94% vs. 11.69%** | 1.75 percentage-point gap |
| Readmission with 2+ prior visits | **22.02%** | 2.56× the rate with no prior visits |

## Business Problem

Hospital Quality Improvement Directors, Case Management leads, and Discharge Pharmacy teams need to know where diabetic patients slip through the cracks between admission and discharge. Raw encounter tables scatter lab results, medication changes, ICD-9 diagnosis codes, prior stays, and discharge destinations across separate fields, making it difficult to spot whether readmissions stem from missed screening, unreviewed changes, or specific post-acute transitions.

**Where do diabetic inpatient encounters drop off across the care funnel (HbA1c testing → elevated result → medication adjustment → no 30-day readmission), and which clinical, utilization, and discharge cohorts have the highest readmission risk?**

![Encounter records, differing cohort risks, and the 30-day hospital readmission problem](assets/business-problem.svg)

Sub analytical questions considered

1. Where is the steepest funnel drop-off?
2. Are HbA1c testing and medication changes associated with lower readmission rates?
3. How does prior inpatient utilization relate to readmission risk?
4. Which discharge destinations have the highest readmission rates?
5. Which primary diagnoses drive readmission volume, and how often is HbA1c testing recorded?
6. Which age and length-of-stay combinations have elevated readmission rates?

## Methodology

1. Set up raw, clean, and analytical_tables schemas in PostgreSQL and standardized 99,340 encounters across 69,987 unique patients - mapping missing attributes to 'Unknown' and missing HbA1c results to 'Not Tested'.
2. Grouped ICD-9 primary diagnoses, discharge dispositions, lengths of stay, and prior stays, keeping Other, Other/External, and Unknown diagnosis buckets separate so differing readmission rates stayed visible.
3. Built a star schema linking 'fact_diabetic_encounters' to four dimensions ('dim_diagnosis', 'dim_discharge_disposition', 'dim_admission_source', 'dim_admission_type'), plus binary KPI flags and sequential funnel flags.
4. Created DAX measures in Power BI (_Measures) for a two-page report: **Overview** (KPIs, 5-stage funnel, 'a1c_result × med_change') and **Root-Cause Analysis** (prior visits, discharge risk, diagnosis volume, and an age × LOS heatmap).

The sequential funnel only advances encounters that pass every prior step: **Eligible (99,340) → HbA1c Tested (16,834) → Elevated `>7`/`>8` (11,912) → Med Adjusted (7,227) → Avoided `<30`-Day Readmission (6,480)**.

## Skills

**PostgreSQL / SQL:** Schema creation, data inspection, null handling, `CASE` expressions, CTEs, joins, aggregations, categorical bucketing, and fact/dimension table preparation.

**Power BI:** Semantic data modeling (`1:*` single-direction relationships), DAX measures, TMDL measures, calculated columns, conditional formatting, KPI cards, slicers, interactive dashboard design.

## Results & Business Recommendations

![Care-transition overview](assets/1_image.png)

![Readmission cohort analysis](assets/2_image.png)

### Key Findings
- **83.05% (82,506)** of stays did not have an HbA1c test. Tested stays came back within 30 days **9.94%** of the time, compared to **11.69%** for untested stays (and **12.47%** when diabetes medicines changed without a test).
- **Circulatory and Respiratory** stays made up **43.1%** of all readmissions, but only **17.6%–17.8%** of them got an HbA1c test (compared to **31.6%** when diabetes was the main reason for the stay).
- Patients with **2+ Prior Visits** were only **14.2%** of stays, yet caused **27.5%** of all readmissions at **22.02%**. That is over **2.5×** higher than first-time stays (**8.59%**).
- Broad discharge labels hide big differences. Rehab (**ID 22**: **27.71%**), psychiatric transfers (**ID 28**: **36.69%**), and nursing facilities (**ID 3**: **14.66%**) returned much more often than patients going home (**9.30%**) or to long-term care hospitals (**ID 23**: **7.28%**).

### Recommendations
1. Call **2+ Prior Visits** patients within 3 days after leaving the hospital, book their clinic follow-up early, and double-check that they know how to take their medicines.
2. Stop using one generic transfer form for every facility. Give **ID 22** (rehab), **ID 3** (SNF), and **ID 28** (psychiatric transfers) their own discharge checklist with clear blood-sugar notes and current medicines.
3. Add a simple reminder on **Circulatory and Respiratory** wards to order an HbA1c test if the patient has not had one in the last 3 months, and have a pharmacist check the **4,685** stays where HbA1c was high but medicines did not change.

## Limitations

- This dataset only shows patterns in past hospital records. It cannot prove why a readmission happened or whether these changes will lower the numbers.
- Outside clinic lab results are not included, so some untested patients may already have had a recent HbA1c test before coming in.
- Hospital costs and personal factors outside the hospital (like medicine affordability or transport) are missing from the data.
- Some fields have a lot of missing values, especially `medical_specialty` (**48.94%** `Unknown`).

## Next Steps

If I had more time, I would:
1. Run a chi-square test in Python to check whether the tested (**9.94%**) vs. untested (**11.69%**) gap holds up inside each diagnosis group.
2. Add a Power BI drill-through page for individual discharge codes (`ID 22`, `ID 3`, `ID 28`) so high-risk settings don't get hidden inside broad groups.
3. Pull unused raw UCI columns (`diag_2`, `diag_3`, specific diabetes drugs) for a simple logistic regression on `<30`-day readmissions, and compare readmission rates against public **CMS**/**AHRQ** cost benchmarks for dollar context in the real world.

## Data Source

UCI Machine Learning Repository, [Diabetes 130-US Hospitals for Years 1999–2008](https://archive.ics.uci.edu/dataset/296/diabetes). The dataset contains de-identified clinical encounter records from 130 US hospitals and integrated delivery networks.
