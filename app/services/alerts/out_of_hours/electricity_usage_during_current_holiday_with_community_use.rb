# frozen_string_literal: true

module Alerts
  module OutOfHours
    class ElectricityUsageDuringCurrentHolidayWithCommunityUse < Alerts::OutOfHours::ElectricityUsageDuringCurrentHoliday
      include UsageDuringCurrentHolidayWithCommunityUse

      def i18n_prefix
        'analytics.alert_electricity_usage_during_current_holiday'
      end
    end
  end
end
