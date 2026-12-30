# frozen_string_literal: true

module Alerts
  module OutOfHours
    class StorageHeaterHeatingOnDuringHolidayWithCommunityUse < Alerts::Heating::StorageHeaterHeatingOnDuringHoliday
      include UsageDuringCurrentHolidayWithCommunityUse
    end
  end
end
