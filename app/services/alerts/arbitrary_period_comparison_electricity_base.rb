module Alerts
  class ArbitraryPeriodComparisonElectricityBase < Alerts::ArbitraryPeriodComparisonBase
    def fuel_type; :electricity end

    def self.template_variables
      specific = { 'Change in between last 2 periods' => dynamic_template_variables(:electricity) }
      specific.merge(superclass.template_variables)
    end
  end
end
