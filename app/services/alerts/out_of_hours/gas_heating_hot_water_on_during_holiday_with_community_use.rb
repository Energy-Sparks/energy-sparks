# frozen_string_literal: true

module Alerts
  module OutOfHours
    class GasHeatingHotWaterOnDuringHolidayWithCommunityUse < AlertGasHeatingHotWaterOnDuringHoliday
      include UsageDuringCurrentHolidayWithCommunityUse
    end
  end
end
