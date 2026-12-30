# frozen_string_literal: true

module Alerts::Heating # rubocop:todo Style/ClassAndModuleChildren
  class TurnHeatingOffStorageHeaters < Alerts::Heating::TurnHeatingOff
    include AlertGasToStorageHeaterSubstitutionMixIn
    include ElectricityCostCo2Mixin

    def initialize(school)
      super(school, :storage_heater_heating_days)
      @relevance = @school.storage_heaters? ? :relevant : :never_relevant
      set_relevance
    end
  end
end
