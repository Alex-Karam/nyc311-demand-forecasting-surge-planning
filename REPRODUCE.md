# Reproduce the analysis

From the repository root, create a Python 3.14 environment, install with python -m pip install -r requirements.txt, then open nyc311_demand_forecasting.ipynb in JupyterLab and run all cells. The recorded runtime used Python 3.14.6. The notebook reads frozen CSVs and compares its result with the included report extract. It checks archive times against the staffing cutoff and verifies both alert thresholds.

- [NYC 311 source](https://data.cityofnewyork.us/d/erm2-nwe9) and [NYC Open Data terms](https://data.cityofnewyork.us/stories/s/Terms-of-Use/k9k7-3cje). The source control filters HEAT/HOT WATER from 1 January 2020 inclusive to 30 November 2026 exclusive, with local dates grouped by created_date.
- [NOAA/NCEP GFS archive and reuse terms](https://registry.opendata.aws/noaa-gfs-bdp-pds/). The weather columns are derived from archived 0.25° forecasts initialised at 00:00 UTC on the decision day. Samples target 00:00, 06:00, 12:00 and 18:00 local time on the next day, using the nearest grid point to 40.7829° N, 73.9654° W. The minimum is the lowest of four samples. The maximum source-file archive timestamp is compared with the 3 p.m. cutoff. The cache omits 1 December 2022 after an unusable archived record.
- [Optional MySQL rebuild](sql/01_build_daily_demand.sql). Use a fresh project schema and a separately prepared six-column extract (unique_key, created_date, agency, complaint_type, descriptor, borough). Set the server import path and reconcile the exported daily view to [source control](data/nyc311_daily_source_check.csv). The supplied aggregate supports the normal notebook run.

The normal run uses the frozen cache. A fresh archive rebuild has not been tested for this package.
