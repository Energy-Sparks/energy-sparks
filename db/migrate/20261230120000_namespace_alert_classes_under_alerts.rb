# frozen_string_literal: true

class NamespaceAlertClassesUnderAlerts < ActiveRecord::Migration[8.1]
  # Alert classes moved from the analytics gem into the Alerts namespace.
  CLASS_NAMES = {
    'AlertAdditionalPrioritisationData' => 'Alerts::AdditionalPrioritisationData',
    'AlertAnalysisBase' => 'Alerts::AnalysisBase',
    'AlertEconomicTariffCalculations' => 'Alerts::Costs::EconomicTariffCalculations',
    'AlertEnergyAnnualVersusBenchmark' => 'Alerts::Usage::EnergyAnnualVersusBenchmark',
    'AlertImpendingHoliday' => 'Alerts::OutOfHours::ImpendingHoliday',
    'AlertLongTermTrend' => 'Alerts::Usage::LongTermTrend',
    'AlertOutOfHoursBaseUsage' => 'Alerts::OutOfHours::BaseUsage',
    'ManagementSummaryTable' => 'Alerts::Usage::ManagementSummaryTable',
    'AlertChangeInDailyElectricityShortTerm' => 'Alerts::Usage::ChangeInDailyElectricityShortTerm',
    'AlertElectricityAnnualVersusBenchmark' => 'Alerts::Usage::ElectricityAnnualVersusBenchmark',
    'AlertElectricityLongTermTrend' => 'Alerts::Usage::ElectricityLongTermTrend',
    'AlertElectricityOnlyBase' => 'Alerts::ElectricityOnlyBase',
    'AlertElectricityPeakKWVersusBenchmark' => 'Alerts::Usage::ElectricityPeakKWVersusBenchmark',
    'AlertElectricityUsageDuringCurrentHoliday' => 'Alerts::OutOfHours::ElectricityUsageDuringCurrentHoliday',
    'AlertOutOfHoursElectricityUsagePreviousYear' => 'Alerts::OutOfHours::ElectricityUsagePreviousYear',
    'AlertOutOfHoursElectricityUsage' => 'Alerts::OutOfHours::ElectricityUsage',
    'AlertSolarGeneration' => 'Alerts::Solar::Generation',
    'AlertSolarPVBenefitEstimator' => 'Alerts::Solar::PVBenefitEstimator',
    'AlertBaseloadBase' => 'Alerts::Baseload::Base',
    'AlertChangeInElectricityBaseloadShortTerm' => 'Alerts::Baseload::ChangeInElectricityShortTerm',
    'AlertElectricityBaseloadVersusBenchmark' => 'Alerts::Baseload::ElectricityVersusBenchmark',
    'AlertIntraweekBaseloadVariation' => 'Alerts::Baseload::IntraweekVariation',
    'AlertSeasonalBaseloadVariation' => 'Alerts::Baseload::SeasonalVariation',
    'AlertMeterASCLimit' => 'Alerts::Usage::MeterASCLimit',
    'AlertChangeInDailyGasShortTerm' => 'Alerts::Usage::ChangeInDailyGasShortTerm',
    'AlertGasAnnualVersusBenchmark' => 'Alerts::Usage::GasAnnualVersusBenchmark',
    'AlertGasLongTermTrend' => 'Alerts::Usage::GasLongTermTrend',
    'AlertGasModelBase' => 'Alerts::GasModelBase',
    'AlertGasOnlyBase' => 'Alerts::GasOnlyBase',
    'AlertOutOfHoursGasUsagePreviousYear' => 'Alerts::OutOfHours::GasUsagePreviousYear',
    'AlertOutOfHoursGasUsage' => 'Alerts::OutOfHours::GasUsage',
    'AlertWeekendGasConsumptionShortTerm' => 'Alerts::Usage::WeekendGasConsumptionShortTerm',
    'AlertGasHeatingHotWaterOnDuringHoliday' => 'Alerts::Heating::GasHeatingHotWaterOnDuringHoliday',
    'AlertHeatingComingOnTooEarly' => 'Alerts::Usage::HeatingComingOnTooEarly',
    'AlertHeatingDaysBase' => 'Alerts::HeatingDaysBase',
    'AlertHeatingOnSchoolDaysDeprecated' => 'Alerts::Heating::HeatingOnSchoolDaysDeprecated',
    'AlertHeatingSensitivityAdvice' => 'Alerts::Heating::HeatingSensitivityAdvice',
    'AlertOptimumStartAnalysis' => 'Alerts::Heating::OptimumStartAnalysis',
    'AlertSeasonalHeatingSchoolDays' => 'Alerts::Heating::SeasonalHeatingSchoolDays',
    'AlertThermostaticControl' => 'Alerts::Heating::ThermostaticControl',
    'AlertTurnHeatingOff' => 'Alerts::Heating::TurnHeatingOff',
    'AlertHotWaterEfficiency' => 'Alerts::HotWater::Efficiency',
    'AlertHotWaterInsulationAdvice' => 'Alerts::HotWater::InsulationAdvice',
    'AlertHeatingOnSchoolDaysStorageHeatersDeprecated' => 'Alerts::Heating::HeatingOnSchoolDaysStorageHeatersDeprecated',
    'AlertOutOfHoursStorageHeaterUsagePreviousYear' => 'Alerts::OutOfHours::StorageHeaterUsagePreviousYear',
    'AlertPreviousYearHolidayComparisonStorageHeater' => 'Alerts::OutOfHours::PreviousYearHolidayComparisonStorageHeater',
    'AlertSchoolWeekComparisonStorageHeater' => 'Alerts::Usage::SchoolWeekComparisonStorageHeater',
    'AlertSeasonalHeatingSchoolDaysStorageHeaters' => 'Alerts::Heating::SeasonalHeatingSchoolDaysStorageHeaters',
    'AlertStorageHeaterAnnualVersusBenchmark' => 'Alerts::Usage::StorageHeaterAnnualVersusBenchmark',
    'AlertStorageHeaterHeatingOnDuringHoliday' => 'Alerts::Heating::StorageHeaterHeatingOnDuringHoliday',
    'AlertStorageHeaterOutOfHours' => 'Alerts::OutOfHours::StorageHeater',
    'AlertStorageHeaterThermostatic' => 'Alerts::Heating::StorageHeaterThermostatic',
    'AlertStorageHeatersLongTermTrend' => 'Alerts::Usage::StorageHeatersLongTermTrend',
    'AlertTurnHeatingOffStorageHeaters' => 'Alerts::Heating::TurnHeatingOffStorageHeaters',
    'AlertArbitraryPeriodComparisonBase' => 'Alerts::ArbitraryPeriodComparisonBase',
    'AlertArbitraryPeriodComparisonElectricityBase' => 'Alerts::ArbitraryPeriodComparisonElectricityBase',
    'AlertArbitraryPeriodComparisonGasBase' => 'Alerts::ArbitraryPeriodComparisonGasBase',
    'AlertArbitraryPeriodComparisonStorageHeaterBase' => 'Alerts::ArbitraryPeriodComparisonStorageHeaterBase',
    'AlertCommunityPreviousHolidayComparisonElectricity' => 'Alerts::OutOfHours::CommunityPreviousHolidayComparisonElectricity',
    'AlertCommunityPreviousHolidayComparisonGas' => 'Alerts::OutOfHours::CommunityPreviousHolidayComparisonGas',
    'AlertCommunityPreviousYearHolidayComparisonElectricity' => 'Alerts::OutOfHours::CommunityPreviousYearHolidayComparisonElectricity',
    'AlertCommunityPreviousYearHolidayComparisonGas' => 'Alerts::OutOfHours::CommunityPreviousYearHolidayComparisonGas',
    'AlertCommunitySchoolWeekComparisonElectricity' => 'Alerts::Usage::CommunitySchoolWeekComparisonElectricity',
    'AlertCommunitySchoolWeekComparisonGas' => 'Alerts::Usage::CommunitySchoolWeekComparisonGas',
    'AlertConfigurablePeriodElectricityComparison' => 'Alerts::ConfigurablePeriodElectricityComparison',
    'AlertConfigurablePeriodGasComparison' => 'Alerts::ConfigurablePeriodGasComparison',
    'AlertConfigurablePeriodStorageHeaterComparison' => 'Alerts::ConfigurablePeriodStorageHeaterComparison',
    'AlertHolidayAndTermElectricityComparison' => 'Alerts::OutOfHours::HolidayAndTermElectricityComparison',
    'AlertHolidayAndTermGasComparison' => 'Alerts::OutOfHours::HolidayAndTermGasComparison',
    'AlertHolidayAndTermStorageHeaterComparison' => 'Alerts::OutOfHours::HolidayAndTermStorageHeaterComparison',
    'AlertHolidayComparisonBase' => 'Alerts::OutOfHours::HolidayComparisonBase',
    'AlertPeriodComparisonBase' => 'Alerts::PeriodComparisonBase',
    'AlertPreviousHolidayComparisonElectricity' => 'Alerts::OutOfHours::PreviousHolidayComparisonElectricity',
    'AlertPreviousHolidayComparisonGas' => 'Alerts::OutOfHours::PreviousHolidayComparisonGas',
    'AlertPreviousYearHolidayComparisonElectricity' => 'Alerts::OutOfHours::PreviousYearHolidayComparisonElectricity',
    'AlertPreviousYearHolidayComparisonGas' => 'Alerts::OutOfHours::PreviousYearHolidayComparisonGas',
    'AlertSchoolWeekComparisonElectricity' => 'Alerts::Usage::SchoolWeekComparisonElectricity',
    'AlertSchoolWeekComparisonGas' => 'Alerts::Usage::SchoolWeekComparisonGas'
  }.freeze

  VIEWS = %i[
    comparison_annual_change_in_electricity_out_of_hours_uses 3
    comparison_annual_change_in_gas_out_of_hours_uses 2
    comparison_annual_change_in_storage_heater_out_of_hours_uses 2
    comparison_annual_electricity_costs_per_pupils 3
    comparison_annual_electricity_out_of_hours_uses 2
    comparison_annual_energy_costs 2
    comparison_annual_energy_costs_per_units 2
    comparison_annual_energy_uses 2
    comparison_annual_gas_out_of_hours_uses 2
    comparison_annual_heating_costs_per_floor_areas 3
    comparison_annual_storage_heater_out_of_hours_uses 2
    comparison_baseload_per_pupils 2
    comparison_change_in_electricity_since_last_years 4
    comparison_change_in_energy_since_last_years 2
    comparison_change_in_energy_use_since_joined_energy_sparks 2
    comparison_change_in_electricity_holiday_consumption_previous_holidays 2
    comparison_change_in_electricity_holiday_consumption_previous_years_holidays 2
    comparison_change_in_gas_holiday_consumption_previous_holidays 2
    comparison_change_in_gas_holiday_consumption_previous_years_holidays 2
    comparison_change_in_gas_since_last_years 3
    comparison_change_in_solar_pv_since_last_years 2
    comparison_change_in_storage_heaters_since_last_years 3
    comparison_configurable_periods 4
    comparison_electricity_consumption_during_holidays 6
    comparison_electricity_peak_kw_per_pupils 2
    comparison_gas_consumption_during_holidays 5
    comparison_heating_coming_on_too_early 2
    comparison_heating_in_warm_weathers 3
    comparison_heating_vs_hot_waters 2
    comparison_holiday_and_terms 2
    comparison_holiday_usage_last_years 3
    comparison_hot_water_efficiencies 2
    comparison_recent_change_in_baseloads 2
    comparison_seasonal_baseload_variations 2
    comparison_solar_generation_summaries 2
    comparison_solar_pv_benefit_estimates 2
    comparison_storage_heater_consumption_during_holidays 5
    comparison_thermostat_sensitivities 2
    comparison_thermostatic_controls 2
    comparison_weekday_baseload_variations 2
  ].freeze

  def up
    rename_class_names(CLASS_NAMES)
    VIEWS.each_slice(2) { |view, version| update_view view, version: version.to_s.to_i, materialized: true }
  end

  def down
    VIEWS.each_slice(2) { |view, version| update_view view, version: version.to_s.to_i - 1, materialized: true }
    rename_class_names(CLASS_NAMES.invert)
  end

  private

  def rename_class_names(names)
    names.each do |old_name, new_name|
      execute "UPDATE alert_types SET class_name = #{connection.quote(new_name)} " \
              "WHERE class_name = #{connection.quote(old_name)}"
    end
  end
end
