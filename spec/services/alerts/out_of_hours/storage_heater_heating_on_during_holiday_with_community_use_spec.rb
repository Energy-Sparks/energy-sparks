# frozen_string_literal: true

require 'rails_helper'
require_relative 'shared_example_for_holiday_community_usage'

describe Alerts::OutOfHours::StorageHeaterHeatingOnDuringHolidayWithCommunityUse do
  subject(:alert) { described_class.new(meter_collection) }

  it_behaves_like 'an alert for the current holiday with community usage', :storage_heaters
  it_behaves_like 'a never relevant alert', :electricity
end
