# frozen_string_literal: true

module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren -- avoid indentation change so shows as move
  class GasHeatingHotWaterOnDuringHolidayWithCommunityUse < AlertGasHeatingHotWaterOnDuringHoliday
    include UsageDuringCurrentHolidayWithCommunityUse
  end
end
