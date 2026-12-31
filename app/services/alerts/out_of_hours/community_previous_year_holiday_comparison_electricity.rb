module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class CommunityPreviousYearHolidayComparisonElectricity < Alerts::OutOfHours::PreviousYearHolidayComparisonElectricity
    include AlertCommunityUseMixin
  end
end
