--create dimension and fact tables
CREATE TABLE analytical_tables.dim_admission_type AS
SELECT
    admission_type_id,
    admission_type_desc
FROM clean.admission_type;

ALTER TABLE analytical_tables.dim_admission_type
ADD PRIMARY KEY (admission_type_id);

CREATE TABLE analytical_tables.dim_discharge_disposition AS
SELECT
    discharge_disposition_id,
    discharge_desc,
    discharge_group
FROM clean.discharge_disposition;

ALTER TABLE analytical_tables.dim_discharge_disposition
ADD PRIMARY KEY (discharge_disposition_id);


CREATE TABLE analytical_tables.dim_admission_source AS
SELECT
    admission_source_id,
    admission_source_desc
FROM clean.admission_source;

ALTER TABLE analytical_tables.dim_admission_source
ADD PRIMARY KEY (admission_source_id);


CREATE TABLE analytical_tables.dim_diagnosis AS
SELECT DISTINCT
    diag_1 AS diag_code,
    CASE
        WHEN diag_1 = 'Unknown' THEN 'Unknown'
        WHEN diag_1 LIKE 'V%' OR diag_1 LIKE 'E%' THEN 'Other / External'
        WHEN diag_1 LIKE '250%' THEN 'Diabetes'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 390 AND 459 OR diag_1 = '785' THEN 'Circulatory'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 460 AND 519 OR diag_1 = '786' THEN 'Respiratory'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 520 AND 579 OR diag_1 = '787' THEN 'Digestive'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 800 AND 999 THEN 'Injury & Poisoning'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 710 AND 739 THEN 'Musculoskeletal'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 580 AND 629 OR diag_1 = '788' THEN 'Genitourinary'
        WHEN CAST(SPLIT_PART(diag_1, '.', 1) AS INT) BETWEEN 140 AND 239 THEN 'Neoplasms'
        ELSE 'Other'
    END AS diag_category
FROM clean.diabetic_encounters;

ALTER TABLE analytical_tables.dim_diagnosis
ADD PRIMARY KEY (diag_code);

--disease mapping based on diagnosis
SELECT
    d.diag_category,
    COUNT(*) AS total_encounters
FROM clean.diabetic_encounters e
JOIN analytical_tables.dim_diagnosis d
    ON e.diag_1 = d.diag_code
GROUP BY d.diag_category
ORDER BY total_encounters DESC;


CREATE TABLE analytical_tables.fact_diabetic_encounters AS
SELECT
    -- 1. Primary & Foreign Keys
    encounter_id,
    patient_nbr,
    admission_type_id,
    discharge_disposition_id,
    admission_source_id,
    diag_1 AS diag_code,

    -- 2. Patient & Clinical Attributes
    race,
    gender,
    age_group,
    medical_specialty,
    a1c_result,
    insulin,
    med_change,
    diabetes_med,
    readmitted,

    -- 3. Numeric Metrics
    time_in_hospital,
    num_lab_procedures,
    num_medications,
    number_outpatient,
    number_emergency,
    number_inpatient,
    number_diagnoses,

    -- 4. Simple Buckets for Power BI Charts
    CASE
        WHEN time_in_hospital <= 2 THEN '1-2 Days'
        WHEN time_in_hospital <= 5 THEN '3-5 Days'
        WHEN time_in_hospital <= 9 THEN '6-9 Days'
        ELSE '10+ Days'
    END AS los_group,

    CASE
        WHEN number_inpatient = 0 THEN '0 Prior Visits'
        WHEN number_inpatient = 1 THEN '1 Prior Visit'
        ELSE '2+ Prior Visits'
    END AS prior_inpatient_group,

    -- 5. Individual Flags (for standalone KPIs & breakdowns)
    is_a1c_tested,
    is_a1c_elevated,
    is_med_adjusted,
    is_readmitted_30d,
    avoided_readmission_30d,

    -- 6. Sequential Funnel Stage Flags (for exact step-by-step drop-off)
    1 AS stage_1_eligible,
    is_a1c_tested AS stage_2_a1c_tested,
    CASE WHEN is_a1c_tested = 1 AND is_a1c_elevated = 1 THEN 1 ELSE 0 END AS stage_3_elevated_a1c,
    CASE WHEN is_a1c_tested = 1 AND is_a1c_elevated = 1 AND is_med_adjusted = 1 THEN 1 ELSE 0 END AS stage_4_med_adjusted,
    CASE WHEN is_a1c_tested = 1 AND is_a1c_elevated = 1 AND is_med_adjusted = 1 AND avoided_readmission_30d = 1 THEN 1 ELSE 0 END AS stage_5_avoided_readmission

FROM clean.diabetic_encounters;

ALTER TABLE analytical_tables.fact_diabetic_encounters
ADD PRIMARY KEY (encounter_id);
