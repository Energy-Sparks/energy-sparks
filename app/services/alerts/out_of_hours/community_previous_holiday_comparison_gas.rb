module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class CommunityPreviousHolidayComparisonGas < Alerts::OutOfHours::PreviousHolidayComparisonGas
    include AlertPeriodComparisonTemperatureAdjustmentMixin
    include AlertCommunityUseMixin
  end
end
