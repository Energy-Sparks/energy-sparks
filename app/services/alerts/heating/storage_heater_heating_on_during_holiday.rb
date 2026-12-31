module Alerts::Heating # rubocop:todo Style/ClassAndModuleChildren
  class StorageHeaterHeatingOnDuringHoliday < Alerts::OutOfHours::UsageDuringCurrentHolidayBase
    def initialize(school)
      super(school, :storage_heaters)
    end

    def relevance
      return :never_relevant unless @school.storage_heaters?
      super
    end

    def aggregate_meter
      @school.storage_heater_meter
    end

    def heating_type
      I18n.t("analytics.common.storage_heaters")
    end

    def fuel_type
      :storage_heaters
    end

    def i18n_prefix
      'analytics.alert_heating_hot_water_on_during_holiday_base'
    end

    def summary
      if @rating == 0.0
        # i18n-tasks-use I18n.t('analytics.alert_heating_hot_water_on_during_holiday_base.summary')
        I18n.t("#{i18n_prefix}.summary",
          heating_type: heating_type,
          holiday_name: holiday_name,
          date: I18n.l(@asof_date, format: '%A %e %b %Y'),
          cost: FormatUnit.format(:£, @holiday_usage_to_date_gbp, :html),
          project_cost: FormatUnit.format(:£, @holiday_projected_usage_gbp, :html)
        )
      else
        # i18n-tasks-use I18n.t('analytics.alert_heating_hot_water_on_during_holiday_base.heating_not_on')
        I18n.t("#{i18n_prefix}.heating_not_on")
      end
    end

    protected

    def needs_electricity_data?
      false
    end

    def needs_storage_heater_data?
      true
    end
  end
end
