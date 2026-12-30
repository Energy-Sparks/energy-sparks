module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class CommunityPreviousYearHolidayComparisonGas < Alerts::OutOfHours::PreviousYearHolidayComparisonGas
    include AlertPeriodComparisonTemperatureAdjustmentMixin
    include AlertCommunityUseMixin
  end
end
