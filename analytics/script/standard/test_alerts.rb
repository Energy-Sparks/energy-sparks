require 'require_all'
require_relative '../../lib/dashboard.rb'
require_rel '../../test_support'

# module Logging
#   @logger = Logger.new(File.join('log', "alert #{DateTime.now.strftime('%Y-%m-%d %H%M%S')}.log"))
#   logger.level = :debug
# end

# Romilly, gas
asof_date = Date.new(2025, 4, 4)
schools = ['l*']

# Mallaig, storage/electricity
#asof_date = Date.new(2024, 4, 8)
#schools = ['m*']

# Electricity, Ysgol
# asof_date = Date.new(2024, 3, 24)
# schools = ['y*']

overrides = {
  schools:  schools,
  cache_school: false,
  alerts:   { alerts: nil, control: { asof_date: asof_date} },
  alerts:   { alerts: [
    Alerts::Baseload::ElectricityVersusBenchmark
#    Alerts::Heating::ThermostaticControl
#    Alerts::Usage::EnergyAnnualVersusBenchmark,
#    Alerts::Usage::SchoolWeekComparisonGas,
#    Alerts::OutOfHours::ElectricityUsage,
#    Alerts::Baseload::ElectricityVersusBenchmark,
#    Alerts::Usage::HeatingComingOnTooEarly,
#    Alerts::OutOfHours::PreviousYearHolidayComparisonElectricity,
#    Alerts::Solar::PVBenefitEstimator,
#    Alerts::Usage::ElectricityAnnualVersusBenchmark,
#    Alerts::Usage::ElectricityLongTermTrend,
#    Alerts::Usage::GasAnnualVersusBenchmark,
#    Alerts::Usage::EnergyAnnualVersusBenchmark,
#    Alerts::Usage::ElectricityPeakKWVersusBenchmark,
#    Alerts::Baseload::ElectricityVersusBenchmark,
#    Alerts::Baseload::SeasonalVariation,
#    Alerts::Baseload::IntraweekVariation,
#    Alerts::Usage::GasAnnualVersusBenchmark,
#    Alerts::Usage::GasLongTermTrend,
#    Alerts::Baseload::ChangeInElectricityShortTerm,
#    Alerts::OutOfHours::PreviousYearHolidayComparisonElectricity,
#    Alerts::OutOfHours::PreviousHolidayComparisonElectricity,
#    Alerts::OutOfHours::ElectricityUsagePreviousYear
#     Alerts::Solar::Generation
    #Alerts::Usage::EnergyAnnualVersusBenchmark,
    #Alerts::AdditionalPrioritisationData,
    #Alerts::HotWater::Efficiency
#    Alerts::Heating::GasHeatingHotWaterOnDuringHoliday,
#    Alerts::Heating::StorageHeaterHeatingOnDuringHoliday,
#    Alerts::OutOfHours::ElectricityUsageDuringCurrentHoliday
    ],
  control: { asof_date: asof_date, outputs: %i[raw_variables_for_saving html_template_variables], log: [:invalid_alerts] } },
  no_alerts:   { alerts: [], control: { asof_date: asof_date } }
}

script = RunAlerts.default_config.deep_merge(overrides)

RunTests.new(script).run
