# frozen_string_literal: true

require 'rails_helper'

# Guards the workaround in spec/support/rubyzip_dos_time.rb. When the second
# example fails, rubyzip or ActiveSupport has fixed the underlying bug and
# both files should be deleted.
RSpec.describe Zip::DOSTime do
  describe '.from_time under travel_to' do
    it 'returns a DOSTime that can be packed into a zip entry' do
      travel_to Date.new(2025, 9, 1) do
        dos_time = described_class.from_time(Time.current)
        expect(dos_time).to be_a(described_class)
        expect(dos_time.to_binary_dos_time).to eq(0)
        expect(dos_time.to_binary_dos_date).to eq(((2025 - 1980) << 9) + (9 << 5) + 1)
      end
    end

    it 'still needs the workaround (delete spec/support/rubyzip_dos_time.rb and this spec when this fails)' do
      original_from_time = described_class.method(:from_time).super_method
      travel_to Date.new(2025, 9, 1) do
        expect(original_from_time.call(Time.current)).not_to(
          be_a(described_class),
          'rubyzip/ActiveSupport no longer reproduce the bug: remove the workaround'
        )
      end
    end
  end
end
