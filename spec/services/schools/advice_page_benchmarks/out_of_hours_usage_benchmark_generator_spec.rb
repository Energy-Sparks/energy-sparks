require 'rails_helper'
RSpec.describe Schools::AdvicePageBenchmarks::OutOfHoursUsageBenchmarkGenerator, type: :service do
  let(:school)      { create(:school) }
  let(:advice_page) { create(:advice_page, key: :electricity_out_of_hours, fuel_type: :electricity) }
  let(:aggregate_school) { double(:aggregate_school, aggregate_meter: double(:aggregate_meter)) }

  let(:service) { Schools::AdvicePageBenchmarks::OutOfHoursUsageBenchmarkGenerator.new(advice_page: advice_page, school: school, aggregate_school: aggregate_school) }

  describe '#benchmark_school' do
    let(:enough_data) { true }

    before do
      allow_any_instance_of(Usage::OutOfHoursUsageBenchmarkingService).to receive(:enough_data?).and_return(enough_data)
      allow_any_instance_of(Usage::OutOfHoursUsageBenchmarkingService).to receive(:comparison).and_return(
        Schools::Comparison.new(
          school_value: 12,
          benchmark_value: 40 * BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY,
          exemplar_value: 40 * BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY,
          unit: :kwh
        )
      )
    end

    context 'not enough data' do
      let(:enough_data) { false }

      it 'does not benchmark' do
        expect(service.benchmark_school).to be_nil
      end
    end

    context 'with a comparison' do
      it 'returns the comparison category' do
        expect(service.benchmark_school).to eq :exemplar_school
      end
    end
  end
end
