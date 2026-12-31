# frozen_string_literal: true

module Usage
  # Calculates out of hours usage benchmarks for a school, comparing its out of
  # hours consumption against "well managed" (benchmark) and exemplar schools.
  #
  # Encapsulates the benchmark out of hours use percentages, the estimated out of
  # hours usage (kwh, cost and co2) for benchmark schools, and the potential
  # savings from matching them. This mirrors the benchmarking services for
  # baseload, peak and annual usage.
  class OutOfHoursUsageBenchmarkingService
    include AnalysableMixin

    # @param [MeterCollection] meter_collection the school to be benchmarked
    # @param [Symbol] fuel_type the fuel type to be assessed, e.g. +:gas+ or +:electricity+
    # @param [Date] asof_date the date to use as the basis for calculations
    def initialize(meter_collection, fuel_type, asof_date = Date.current)
      validate_meter_collection(meter_collection, fuel_type)
      @meter_collection = meter_collection
      @fuel_type = fuel_type
      @asof_date = asof_date
    end

    # Benchmarking requires a years worth of data, as the benchmarks are based
    # on average consumption across a year.
    def enough_data?
      meter_data_checker.one_years_data?
    end

    def data_available_from
      meter_data_checker.date_when_enough_data_available(365)
    end

    # The benchmark out of hours use percent for the given comparison school type.
    #
    # Supported comparisons are: :benchmark_school, or :exemplar_school
    #
    # @param [Symbol] compare the type of benchmark school to be used as comparison
    # @return [Float] the expected proportion of usage out of hours
    def out_of_hours_use_percent(compare: :benchmark_school)
      case compare
      when :benchmark_school then benchmark_percent
      when :exemplar_school then exemplar_percent
      else
        raise 'Invalid comparison'
      end
    end

    # The school's actual out of hours usage over the last year.
    #
    # @return [CombinedUsageMetric] kwh, cost, co2 and percent out of hours
    def school_out_of_hours_usage
      usage_breakdown.out_of_hours
    end

    # The estimated annual out of hours usage for a benchmark school of the
    # given type. Costs and emissions are based on the school's current tariffs,
    # as these are estimates of future usage.
    #
    # Supported comparisons are: :benchmark_school, or :exemplar_school
    #
    # @param [Symbol] compare the type of benchmark school to be used as comparison
    # @return [CombinedUsageMetric] the estimated usage
    def annual_usage(compare: :benchmark_school)
      percent = out_of_hours_use_percent(compare: compare)
      kwh = total_annual_kwh * percent
      CombinedUsageMetric.new(
        kwh: kwh,
        gbp: kwh * current_blended_rate_gbp_per_kwh,
        co2: kwh * co2_per_kwh,
        percent: percent
      )
    end

    # Compare the school's out of hours usage against a benchmark school of the
    # given type to estimate potential savings. Uses current tariffs as these
    # are future savings.
    #
    # @param [Symbol] versus the type of benchmark school to be used as comparison
    # @return [CombinedUsageMetric] the estimated savings
    def estimated_savings(versus: :benchmark_school)
      saving_kwh = school_out_of_hours_usage.kwh - annual_usage(compare: versus).kwh
      CombinedUsageMetric.new(
        kwh: saving_kwh,
        gbp: saving_kwh * current_blended_rate_gbp_per_kwh,
        co2: saving_kwh * co2_per_kwh
      )
    end

    # Comparison of the school's out of hours kwh against benchmark schools, for
    # use with the school comparison component.
    #
    # @return [Schools::Comparison]
    def comparison
      Schools::Comparison.new(
        school_value: school_out_of_hours_usage.kwh,
        benchmark_value: annual_usage(compare: :benchmark_school).kwh,
        exemplar_value: annual_usage(compare: :exemplar_school).kwh,
        unit: :kwh
      )
    end

    private

    def benchmark_percent
      case @fuel_type
      when :electricity then BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY
      when :gas then BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_GAS
      when :storage_heater then BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_STORAGE_HEATER
      end
    end

    def exemplar_percent
      case @fuel_type
      when :electricity then BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY
      when :gas then BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_GAS
      when :storage_heater then BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_STORAGE_HEATER
      end
    end

    def total_annual_kwh
      usage_breakdown.total.kwh
    end

    def usage_breakdown
      @usage_breakdown ||= Usage::UsageBreakdownService.new(
        meter_collection: @meter_collection,
        fuel_type: @fuel_type,
        asof_date: @asof_date
      ).usage_breakdown
    end

    def aggregate_meter
      @meter_collection.aggregate_meter(@fuel_type)
    end

    def current_blended_rate_gbp_per_kwh
      aggregate_meter.amr_data.current_tariff_rate_gbp_per_kwh
    end

    def co2_per_kwh
      rate_calculator.blended_co2_per_kwh
    end

    def rate_calculator
      @rate_calculator ||= Costs::BlendedRateCalculator.new(aggregate_meter)
    end

    def meter_data_checker
      @meter_data_checker ||= Util::MeterDateRangeChecker.new(aggregate_meter, @asof_date)
    end

    def validate_meter_collection(meter_collection, fuel_type)
      return if meter_collection.aggregate_meter(fuel_type)

      raise EnergySparksUnexpectedStateException, 'School does not have this fuel type'
    end
  end
end
