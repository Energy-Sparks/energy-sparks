module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class HolidayAndTermGasComparison < Alerts::ArbitraryPeriodComparisonGasBase
    include AlertHolidayAndTermComparisonMixin
  end
end
