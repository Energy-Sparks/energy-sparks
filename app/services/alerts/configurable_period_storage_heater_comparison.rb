# frozen_string_literal: true

module Alerts
  class ConfigurablePeriodStorageHeaterComparison < Alerts::ArbitraryPeriodComparisonStorageHeaterBase
    include AlertArbitraryPeriodConfigurableComparisonMixIn
  end
end
