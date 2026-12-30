SELECT latest_runs.id,
       energy.*,
       storage.temperature_adjusted_previous_year_kwh,
       storage.temperature_adjusted_percent

FROM
  (
    SELECT alert_generation_run_id, school_id,
      json.previous_year_storage_heaters_kwh AS previous_year_kwh,
      json.current_year_storage_heaters_kwh AS current_year_kwh,
      json.previous_year_storage_heaters_co2 AS previous_year_co2,
      json.current_year_storage_heaters_co2 AS current_year_co2,
      json.previous_year_storage_heaters_gbpcurrent AS previous_year_gbp,
      json.current_year_storage_heaters_gbpcurrent AS current_year_gbp
    FROM alerts, alert_types, jsonb_to_record(variables) AS json(
      previous_year_storage_heaters_kwh float,
      current_year_storage_heaters_kwh float,
      previous_year_storage_heaters_co2 float,
      current_year_storage_heaters_co2 float,
      previous_year_storage_heaters_gbpcurrent float,
      current_year_storage_heaters_gbpcurrent float
    )
    WHERE alerts.alert_type_id = alert_types.id and alert_types.class_name='Alerts::Usage::EnergyAnnualVersusBenchmark'
  ) AS energy,
  (
    SELECT alert_generation_run_id, school_id, json.*
    FROM alerts, alert_types, jsonb_to_record(variables) AS json(
      temperature_adjusted_previous_year_kwh float,
      temperature_adjusted_percent float
    )
    WHERE alerts.alert_type_id = alert_types.id and alert_types.class_name='Alerts::Usage::StorageHeaterAnnualVersusBenchmark'
  ) AS storage,
  (
    SELECT DISTINCT ON (school_id) id
    FROM alert_generation_runs
    ORDER BY school_id, created_at DESC
  ) latest_runs
WHERE
  energy.alert_generation_run_id = latest_runs.id AND
  storage.alert_generation_run_id = latest_runs.id;
