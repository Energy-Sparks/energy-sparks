# frozen_string_literal: true

module Alerts
  class ConfigurablePeriodGasComparison < Alerts::ArbitraryPeriodComparisonGasBase
    include AlertArbitraryPeriodConfigurableComparisonMixIn
  end
end
