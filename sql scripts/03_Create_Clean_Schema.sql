DROP TABLE IF EXISTS clean.diabetic_encounters;

CREATE TABLE clean.diabetic_encounters AS
SELECT
    -- 1. Identifiers
    CAST(encounter_id AS BIGINT) AS encounter_id,
    CAST(patient_nbr AS BIGINT)  AS patient_nbr,

    -- 2. Demographics (clean '?' to 'Unknown')
    CASE 
        WHEN race IS NULL OR TRIM(race) IN ('?', '') THEN 'Unknown'
        ELSE TRIM(race)
    END AS race,
    TRIM(gender) AS gender,
    TRIM(age)    AS age_group,

    -- 3. Admission & Discharge IDs + Specialty
    CAST(admission_type_id AS INT)        AS admission_type_id,
    CAST(discharge_disposition_id AS INT) AS discharge_disposition_id,
    CAST(admission_source_id AS INT)      AS admission_source_id,
    CASE 
        WHEN medical_specialty IS NULL OR TRIM(medical_specialty) IN ('?', '') THEN 'Unknown'
        ELSE TRIM(medical_specialty)
    END AS medical_specialty,

    -- 4. Clinical & Utilization Metrics
    CAST(time_in_hospital AS INT)   AS time_in_hospital,
    CAST(num_lab_procedures AS INT) AS num_lab_procedures,
    CAST(num_medications AS INT)    AS num_medications,
    CAST(number_outpatient AS INT)  AS number_outpatient,
    CAST(number_emergency AS INT)   AS number_emergency,
    CAST(number_inpatient AS INT)   AS number_inpatient,
    CAST(number_diagnoses AS INT)   AS number_diagnoses,
    CASE 
        WHEN diag_1 IS NULL OR TRIM(diag_1) IN ('?', '') THEN 'Unknown'
        ELSE TRIM(diag_1)
    END AS diag_1,

    -- 5. Core Funnel Columns
    CASE 
        WHEN "A1Cresult" IS NULL OR TRIM("A1Cresult") IN ('None', '') THEN 'Not Tested'
        ELSE TRIM("A1Cresult")
    END AS a1c_result,
    TRIM(insulin)       AS insulin,
    TRIM(change)        AS med_change,
    TRIM("diabetesMed") AS diabetes_med,
    TRIM(readmitted)    AS readmitted,

    -- 6. Simple Funnel Flags (1 = Yes, 0 = No)
    CASE WHEN "A1Cresult" IN ('Norm', '>7', '>8') THEN 1 ELSE 0 END AS is_a1c_tested,
    CASE WHEN "A1Cresult" IN ('>7', '>8')         THEN 1 ELSE 0 END AS is_a1c_elevated,
    CASE WHEN change = 'Ch' AND "diabetesMed" = 'Yes' THEN 1 ELSE 0 END AS is_med_adjusted,
    CASE WHEN readmitted = '<30'                  THEN 1 ELSE 0 END AS is_readmitted_30d,
    CASE WHEN readmitted <> '<30'                 THEN 1 ELSE 0 END AS avoided_readmission_30d

FROM raw.diabetic_data
WHERE
    -- Exclude Expired (11, 19, 20, 21) and Hospice (13, 14) patients
    CAST(discharge_disposition_id AS INT) NOT IN (11, 13, 14, 19, 20, 21)
    -- Exclude invalid gender rows (only 3 rows in dataset)
    AND TRIM(gender) <> 'Unknown/Invalid';

-- count check 
SELECT
    COUNT(*) AS total_clean_rows,
    SUM(is_a1c_tested) AS a1c_tested_count,
    SUM(is_a1c_elevated) AS a1c_elevated_count,
    SUM(is_med_adjusted) AS med_adjusted_count,
    SUM(is_readmitted_30d) AS readmitted_30d_count
FROM clean.diabetic_encounters;