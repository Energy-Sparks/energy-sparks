module Alerts::Heating # rubocop:todo Style/ClassAndModuleChildren
  class StorageHeaterThermostatic < Alerts::Heating::ThermostaticControl
    include AlertGasToStorageHeaterSubstitutionMixIn
    include ElectricityCostCo2Mixin
    def initialize(school)
      super(school, :storage_heater_thermostatic)
      @relevance = @school.storage_heaters? ? :relevant : :never_relevant
    end

    def thermostatic_chart
      :storage_heater_thermostatic
    end
  end
end
