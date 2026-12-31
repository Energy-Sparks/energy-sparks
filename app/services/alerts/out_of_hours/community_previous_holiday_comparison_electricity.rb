module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren
  class CommunityPreviousHolidayComparisonElectricity < Alerts::OutOfHours::PreviousHolidayComparisonElectricity
    include AlertCommunityUseMixin
  end
end
