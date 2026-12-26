-- Optional MySQL rebuild using a separately prepared six-column source extract.
-- Set the LOAD DATA path to an approved server import location. Use a fresh project schema.

-- 02. Create and select the project schema

CREATE SCHEMA IF NOT EXISTS nyc311_demand_forecasting
    DEFAULT CHARACTER SET utf8mb4;

USE nyc311_demand_forecasting;

SELECT DATABASE() AS active_schema;

########################################################

-- 03. Create the request-level source table

CREATE TABLE IF NOT EXISTS nyc311_demand_forecasting.service_requests (
    unique_key     VARCHAR(32)  NOT NULL,
    created_date   DATETIME(3)  NOT NULL,
    agency         VARCHAR(32),
    complaint_type VARCHAR(100) NOT NULL,
    descriptor     VARCHAR(255),
    borough        VARCHAR(50),
    PRIMARY KEY (unique_key)
) ENGINE = InnoDB;

SHOW COLUMNS FROM nyc311_demand_forecasting.service_requests;

########################################################

-- 04. Load service requests for review before committing

START TRANSACTION;

LOAD DATA INFILE '/path/to/mysql-upload/nyc311_heat_hot_water_import.csv'
INTO TABLE nyc311_demand_forecasting.service_requests
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(unique_key, created_date, @agency, complaint_type, @descriptor, @borough)
SET agency = NULLIF(@agency, ''),
    descriptor = NULLIF(@descriptor, ''),
    borough = NULLIF(@borough, '');

SHOW WARNINGS LIMIT 10;

########################################################

-- 05. Reconcile the loaded rows before committing

SELECT
    COUNT(*) AS loaded_requests,
    COUNT(DISTINCT DATE(created_date)) AS dates_with_requests,
    DATE(MIN(created_date)) AS first_request_date,
    DATE(MAX(created_date)) AS last_request_date,
    SUM(complaint_type <> 'HEAT/HOT WATER') AS other_complaint_rows
FROM nyc311_demand_forecasting.service_requests;

########################################################

COMMIT;

########################################################

-- 07. Create the calendar table

CREATE TABLE IF NOT EXISTS nyc311_demand_forecasting.calendar (
    calendar_date DATE NOT NULL,
    PRIMARY KEY (calendar_date)
) ENGINE = InnoDB;

SHOW COLUMNS FROM nyc311_demand_forecasting.calendar;

########################################################

-- 08. Populate the calendar for the verified extract window

SET @previous_cte_depth = @@SESSION.cte_max_recursion_depth;
SET SESSION cte_max_recursion_depth = 3000;

START TRANSACTION;

INSERT INTO nyc311_demand_forecasting.calendar (calendar_date)
WITH RECURSIVE date_series AS (
    SELECT CAST('2020-01-01' AS DATE) AS calendar_date

    UNION ALL

    SELECT calendar_date + INTERVAL 1 DAY
    FROM date_series
    WHERE calendar_date < '2026-11-29'
)
SELECT calendar_date
FROM date_series;

SET SESSION cte_max_recursion_depth = @previous_cte_depth;

SELECT
    COUNT(*) AS calendar_dates,
    MIN(calendar_date) AS first_date,
    MAX(calendar_date) AS last_date
FROM nyc311_demand_forecasting.calendar;

########################################################

COMMIT;

########################################################

-- 10. Build and reconcile the daily demand view

CREATE OR REPLACE VIEW nyc311_demand_forecasting.v_daily_demand AS
SELECT
    c.calendar_date AS request_date,
    d.request_count
FROM nyc311_demand_forecasting.calendar AS c
LEFT JOIN (
    SELECT DATE(created_date) AS request_date, COUNT(*) AS request_count
    FROM nyc311_demand_forecasting.service_requests
    GROUP BY DATE(created_date)
) AS d
    ON d.request_date = c.calendar_date;

SELECT
    COUNT(*) AS calendar_dates,
    COUNT(request_count) AS dates_with_requests,
    SUM(request_count IS NULL) AS missing_dates,
    SUM(request_count) AS total_requests
FROM nyc311_demand_forecasting.v_daily_demand;

########################################################

-- 11. Profile borough labels and missing geography

SELECT
    COALESCE(NULLIF(TRIM(borough), ''), '(Missing)') AS borough_label,
    COUNT(*) AS request_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM nyc311_demand_forecasting.service_requests
GROUP BY borough_label
ORDER BY request_count DESC;

########################################################

-- 12. Create the request-level reporting view

CREATE OR REPLACE VIEW nyc311_demand_forecasting.v_service_requests_reporting AS
SELECT
    unique_key,
    created_date,
    DATE(created_date) AS request_date,
    agency,
    complaint_type,
    descriptor,
    CASE
        WHEN borough IS NULL OR TRIM(borough) = '' THEN 'Unknown'
        WHEN UPPER(TRIM(borough)) = 'UNSPECIFIED' THEN 'Unknown'
        ELSE UPPER(TRIM(borough))
    END AS borough_label
FROM nyc311_demand_forecasting.service_requests;

SELECT
    COUNT(*) AS reporting_requests,
    SUM(borough_label = 'Unknown') AS unknown_borough_requests
FROM nyc311_demand_forecasting.v_service_requests_reporting;

########################################################

-- 13. Build and check the daily borough breakdown

CREATE OR REPLACE VIEW nyc311_demand_forecasting.v_daily_demand_by_borough AS
SELECT
    request_date,
    borough_label,
    COUNT(*) AS request_count
FROM nyc311_demand_forecasting.v_service_requests_reporting
GROUP BY request_date, borough_label;

SELECT
    borough_label,
    SUM(request_count) AS total_requests
FROM nyc311_demand_forecasting.v_daily_demand_by_borough
GROUP BY borough_label
ORDER BY total_requests DESC;

########################################################

-- 14. Export the citywide daily demand series

SELECT
    request_date,
    request_count
FROM nyc311_demand_forecasting.v_daily_demand
ORDER BY request_date;

########################################################
