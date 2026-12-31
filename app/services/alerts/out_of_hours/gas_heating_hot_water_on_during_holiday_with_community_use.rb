# frozen_string_literal: true

module Alerts
  module OutOfHours
    class GasHeatingHotWaterOnDuringHolidayWithCommunityUse < Alerts::Heating::GasHeatingHotWaterOnDuringHoliday
      include UsageDuringCurrentHolidayWithCommunityUse
    end
  end
end
