module Alerts::Usage # rubocop:todo Style/ClassAndModuleChildren
  class StorageHeaterAnnualVersusBenchmark < Alerts::Usage::GasAnnualVersusBenchmark
    include AlertGasToStorageHeaterSubstitutionMixIn
    include ElectricityCostCo2Mixin
    def initialize(school)
      super(school, :storage_heater_annual_benchmark)
      @relevance = @school.storage_heaters? ? :relevant : :never_relevant
    end

    private def dd_adj(asof_date)
      BenchmarkMetrics.normalise_degree_days(@school.temperatures, @school.holidays, :electricity, asof_date)
    end
  end
end
