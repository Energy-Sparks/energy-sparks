module Alerts
  class ArbitraryPeriodComparisonStorageHeaterBase < Alerts::ArbitraryPeriodComparisonBase
    include AlertPeriodComparisonTemperatureAdjustmentMixin
    include AlertPeriodComparisonGasMixin
    include AlertGasToStorageHeaterSubstitutionMixIn
    include ElectricityCostCo2Mixin

    def self.template_variables
      AlertPeriodComparisonGasMixin.template_variables.merge(superclass.template_variables)
    end

    def fuel_type; :electricity end
  end
end
