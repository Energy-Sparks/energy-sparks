# frozen_string_literal: true

module Alerts
  module OutOfHours
    class StorageHeaterHeatingOnDuringHolidayWithCommunityUse < AlertStorageHeaterHeatingOnDuringHoliday
      include UsageDuringCurrentHolidayWithCommunityUse
    end
  end
end
