module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class HolidayAndTermStorageHeaterComparison < Alerts::ArbitraryPeriodComparisonStorageHeaterBase
    include AlertHolidayAndTermComparisonMixin
  end
end
