# frozen_string_literal: true

module Alerts
  module OutOfHours
    class ElectricityUsageDuringCurrentHolidayWithCommunityUse < AlertElectricityUsageDuringCurrentHoliday
      include UsageDuringCurrentHolidayWithCommunityUse

      def i18n_prefix
        "analytics.#{AlertElectricityUsageDuringCurrentHoliday.name.underscore}"
      end
    end
  end
end
