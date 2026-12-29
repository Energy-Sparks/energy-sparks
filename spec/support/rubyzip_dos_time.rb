# frozen_string_literal: true

# Workaround for rubyzip >= 3.10.0 under ActiveSupport's travel_to/freeze_time.
#
# Zip::DOSTime.from_time builds instances via Time.new (rubyzip PR #713), but
# travel_to stubs Time.new to always return a plain Time, even when called on
# a subclass. Zip entries then lose #to_binary_dos_time and writing a zip
# raises NoMethodError. Same symptom as rubyzip issues #309 and #327.
#
# The patch only intervenes when the original from_time returns a plain Time,
# so it becomes a no-op as soon as rubyzip or ActiveSupport fixes this.
# spec/lib/zip/dos_time_spec.rb fails once that happens: delete both files
# at that point.
module RubyzipDosTimeTravelToFix
  def from_time(time)
    dos_time = super
    return dos_time if dos_time.is_a?(Zip::DOSTime)

    # Rebuild without going through the stubbed Time.new, keeping the UTC
    # offset just as the original implementation does.
    offset = time.utc_offset if time.respond_to?(:utc_offset)
    Zip::DOSTime.allocate.tap do |dos_time|
      dos_time.send(:initialize, time.year, time.month, time.day, time.hour, time.min, time.sec, offset)
    end
  end
end
Zip::DOSTime.singleton_class.prepend(RubyzipDosTimeTravelToFix)
