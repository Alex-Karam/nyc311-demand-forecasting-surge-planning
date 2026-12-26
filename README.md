# NYC 311 Demand Forecasting and Surge Planning

By 3 p.m. New York time, should a planner arrange extra cover for tomorrow? Adding archived temperature forecasts reduced mean absolute error from 644.3 to 390.0 requests per day, about 39%, across 151 held-out dates.

The weather-enabled Poisson model warned the previous afternoon for all five observed surge starts. It produced 14 false-alert days at the primary 1.25× threshold and six at the stricter 1.50× threshold. Both alert thresholds also require 100 extra requests above the weekday reference. Five episodes give limited evidence about future reliability.

## 24 January 2026

The 3 p.m. forecast for 24 January 2026 was 3,947 requests, above the stricter alert trigger of 2,691. Actual demand was 5,614. Under illustrative staffing assumptions, a full temporary roster could cover 4,200 requests, leaving 1,414 above capacity. The alert gave the planner time to arrange cover and escalate the remaining gap.

## Data and method

I reconciled 1,719,609 NYC 311 heat and hot-water requests in MySQL across 2,525 calendar dates, preserving five missing demand counts. In Python I compared Poisson models with and without archived NOAA GFS temperature forecasts. Demand inputs used completed counts through two days before the target. Model and alert selection used July 2024 to June 2025. The held-out winter ran from November 2025 through March 2026.

The observed surge label requires at least twice the mean of the prior four matching weekdays and at least 100 extra requests. The weather model underpredicted by about 205 requests a day on average, with MAE of 1,007 at episode starts.

Both staffing buffers use the same gradient boosting point forecast. Across the 151 held-out days, the fixed buffer covered 74.8% of days and the GARCH buffer covered 82.1%. GARCH called for capacity for about 305 more requests per day on average. Both fell short of the 90% coverage target. On 24 January, actual demand of 5,614 exceeded both upper forecasts, 3,945 with the fixed buffer and 4,679 with GARCH.

## Hypothetical payments rollout

In the high-contact scenario for a hypothetical payments launch to 100,000 customers, the faster rollout generates 3,250 contacts on Day 1, 350 above the 2,900-contact capacity with temporary cover before adding backlog. The phased rollout peaks at 2,700. The example shows how a planner could pace cohorts and review actual demand and backlog before the next release.

## Report and reproduction

- [Six-page report preview](report/report-preview.pdf). Page 3 shows the full held-out timeline and ranks the seven forecasts by mean absolute error. Page 4 compares the staffing buffers. Page 6 shows the hypothetical rollout.
- [January 2025 model-selection example](charts/january_2025_forecasts_with_and_without_weather.png)
- [January 2025 model-selection demand and forecast temperatures](charts/january_2025_demand_and_forecast_temperature.png)
- [Executed notebook](nyc311_demand_forecasting.ipynb)
- [Reproduction and sources](REPRODUCE.md)

The six-page report preview shows the planned Power BI layout. The native Power BI report and its PDF export are pending.
