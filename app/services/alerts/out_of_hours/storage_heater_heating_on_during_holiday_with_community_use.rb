# frozen_string_literal: true

module Alerts::OutOfHours # rubocop:todo Style/ClassAndModuleChildren -- avoid indentation change so shows as move
  class StorageHeaterHeatingOnDuringHolidayWithCommunityUse < AlertStorageHeaterHeatingOnDuringHoliday
    include UsageDuringCurrentHolidayWithCommunityUse
  end
end
