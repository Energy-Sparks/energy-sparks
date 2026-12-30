module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class HolidayAndTermElectricityComparison < Alerts::ArbitraryPeriodComparisonElectricityBase
    include AlertHolidayAndTermComparisonMixin
  end
end
