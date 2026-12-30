module Alerts
  class ArbitraryPeriodComparisonGasBase < Alerts::ArbitraryPeriodComparisonBase
    include AlertPeriodComparisonTemperatureAdjustmentMixin
    include AlertPeriodComparisonGasMixin

    def self.template_variables
      AlertPeriodComparisonGasMixin.template_variables.merge(superclass.template_variables)
    end

    def fuel_type; :gas end
  end
end
