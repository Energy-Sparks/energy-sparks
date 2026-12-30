module Alerts::Heating # rubocop:todo Style/ClassAndModuleChildren
  #NOTE: this doesn't seem to be setup in the application, as its not registered
  #in the database. Should it be removed?
  #Was removed from live system around 2022-04-11 and replaced by above
  class HeatingOnSchoolDaysStorageHeatersDeprecated < Alerts::Heating::HeatingOnSchoolDaysDeprecated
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
