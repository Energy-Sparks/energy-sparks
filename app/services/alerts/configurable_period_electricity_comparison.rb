# frozen_string_literal: true

module Alerts
  class ConfigurablePeriodElectricityComparison < Alerts::ArbitraryPeriodComparisonElectricityBase
    include AlertArbitraryPeriodConfigurableComparisonMixIn
  end
end
