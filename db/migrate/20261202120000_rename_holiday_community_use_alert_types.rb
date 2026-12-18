# frozen_string_literal: true

class RenameHolidayCommunityUseAlertTypes < ActiveRecord::Migration[8.1]
  CLASS_NAMES = {
    'Alerts::Electricity::UsageDuringCurrentHolidayWithCommunityUse' =>
      'Alerts::OutOfHours::ElectricityUsageDuringCurrentHolidayWithCommunityUse',
    'Alerts::Gas::HeatingHotWaterOnDuringHolidayWithCommunityUse' =>
      'Alerts::OutOfHours::GasHeatingHotWaterOnDuringHolidayWithCommunityUse',
    'Alerts::StorageHeater::HeatingOnDuringHolidayWithCommunityUse' =>
      'Alerts::OutOfHours::StorageHeaterHeatingOnDuringHolidayWithCommunityUse'
  }.freeze

  def up
    rename_class_names(CLASS_NAMES)
    update_view :comparison_electricity_consumption_during_holidays, version: 5, materialized: true
    update_view :comparison_gas_consumption_during_holidays, version: 4, materialized: true
    update_view :comparison_storage_heater_consumption_during_holidays, version: 4, materialized: true
  end

  def down
    # The previous view definitions only recognise the old class names.
    rename_class_names(CLASS_NAMES.invert)
    update_view :comparison_electricity_consumption_during_holidays, version: 4, materialized: true
    update_view :comparison_gas_consumption_during_holidays, version: 3, materialized: true
    update_view :comparison_storage_heater_consumption_during_holidays, version: 3, materialized: true
  end

  private

  def rename_class_names(names)
    names.each do |old_name, new_name|
      old_value = connection.quote(old_name)
      new_value = connection.quote(new_name)
      if connection.select_value(<<~SQL.squish)
        SELECT EXISTS (SELECT 1 FROM alert_types WHERE class_name = #{old_value})
           AND EXISTS (SELECT 1 FROM alert_types WHERE class_name = #{new_value})
      SQL
        raise "Both #{old_name} and #{new_name} exist in alert_types; resolve the duplicate before migrating"
      end

      execute "UPDATE alert_types SET class_name = #{new_value} WHERE class_name = #{old_value}"
    end
  end
end
