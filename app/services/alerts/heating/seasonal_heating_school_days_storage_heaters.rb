module Alerts::Heating # rubocop:todo Style/ClassAndModuleChildren
  class SeasonalHeatingSchoolDaysStorageHeaters < Alerts::Heating::SeasonalHeatingSchoolDays
    include AlertGasToStorageHeaterSubstitutionMixIn
    include ElectricityCostCo2Mixin
    def initialize(school)
      super(school, :storage_heater_heating_days)
      @relevance = @school.storage_heaters? ? :relevant : :never_relevant
    end

    def heating_on_off_chart
      :heating_on_by_week_with_breakdown_storage_heaters
    end
  end
end
