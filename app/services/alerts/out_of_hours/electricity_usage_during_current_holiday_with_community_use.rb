# frozen_string_literal: true

module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren -- avoid indentation change so shows as move
  class ElectricityUsageDuringCurrentHolidayWithCommunityUse < AlertElectricityUsageDuringCurrentHoliday
    include UsageDuringCurrentHolidayWithCommunityUse

    def i18n_prefix
      "analytics.#{AlertElectricityUsageDuringCurrentHoliday.name.underscore}"
    end
  end
end
