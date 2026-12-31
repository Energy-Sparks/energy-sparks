module Schools
  module AdvicePageBenchmarks
    class OutOfHoursUsageBenchmarkGenerator < SchoolBenchmarkGenerator
      def benchmark_school
        return unless benchmarking_service.enough_data?

        benchmarking_service.comparison.category
      end

      private

      def benchmarking_service
        @benchmarking_service ||= ::Usage::OutOfHoursUsageBenchmarkingService.new(
          @aggregate_school,
          advice_page_fuel_type
        )
      end
    end
  end
end
