# frozen_string_literal: true

require 'rails_helper'

describe Usage::OutOfHoursUsageBenchmarkingService, :aggregate_failures, type: :service do
  subject(:service) { described_class.new(meter_collection, fuel_type, asof_date) }

  let(:fuel_type) { :electricity }

  let(:amr_start_date) { Date.new(2021, 12, 31) }
  let(:amr_end_date)   { Date.new(2022, 12, 31) }
  let(:amr_data) do
    build(:amr_data, :with_date_range, :with_grid_carbon_intensity,
          grid_carbon_intensity:, start_date: amr_start_date, end_date: amr_end_date,
          kwh_data_x48: Array.new(48) { 10.0 })
  end
  let(:grid_carbon_intensity) do
    build(:grid_carbon_intensity, :with_days, start_date: amr_start_date, end_date: amr_end_date,
                                              kwh_data_x48: Array.new(48) { 0.2 })
  end
  let(:meter) do
    build(:meter, :with_flat_rate_tariffs, type: fuel_type, amr_data: amr_data,
                                           tariff_start_date: amr_start_date, tariff_end_date: amr_end_date)
  end
  let(:meter_collection) { build(:meter_collection) }
  let(:asof_date) { Date.new(2022, 12, 31) }

  # A breakdown where 100,000 kWh of the 175,000 kWh annual total is out of hours
  let(:out_of_hours) { CombinedUsageMetric.new(kwh: 100_000.0, gbp: 10_000.0, co2: 20_000.0, percent: 0.57) }
  let(:usage_breakdown) do
    Usage::UsageBreakdown.new(
      holiday: CombinedUsageMetric.new(kwh: 100_000.0, gbp: 10_000.0, co2: 20_000.0),
      school_day_closed: CombinedUsageMetric.new(kwh: 0.0, gbp: 0.0, co2: 0.0),
      school_day_open: CombinedUsageMetric.new(kwh: 75_000.0, gbp: 7_500.0, co2: 15_000.0),
      weekend: CombinedUsageMetric.new(kwh: 0.0, gbp: 0.0, co2: 0.0),
      out_of_hours:,
      community: CombinedUsageMetric.new(kwh: 0.0, gbp: 0.0, co2: 0.0),
      fuel_type:
    )
  end

  before do
    allow(meter_collection).to receive(:aggregate_meter).and_return(meter)
    meter.set_tariffs
    allow(Usage::UsageBreakdownService).to receive(:new)
      .and_return(instance_double(Usage::UsageBreakdownService, usage_breakdown:))
  end

  describe '#enough_data?' do
    it 'returns true with a year of data' do
      expect(service.enough_data?).to be true
    end

    context 'with limited data' do
      let(:amr_start_date) { Date.new(2022, 12, 1) }

      it 'returns false' do
        expect(service.enough_data?).to be false
      end
    end
  end

  describe '#out_of_hours_use_percent' do
    it 'returns the benchmark percent for electricity' do
      expect(service.out_of_hours_use_percent(compare: :benchmark_school))
        .to eq(BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
    end

    it 'returns the exemplar percent for electricity' do
      expect(service.out_of_hours_use_percent(compare: :exemplar_school))
        .to eq(BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
    end

    context 'with gas' do
      let(:fuel_type) { :gas }

      it 'returns the benchmark percent for gas' do
        expect(service.out_of_hours_use_percent(compare: :benchmark_school))
          .to eq(BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_GAS)
      end

      it 'returns the exemplar percent for gas' do
        expect(service.out_of_hours_use_percent(compare: :exemplar_school))
          .to eq(BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_GAS)
      end
    end

    it 'raises for an invalid comparison' do
      expect { service.out_of_hours_use_percent(compare: :other_school) }.to raise_error('Invalid comparison')
    end
  end

  describe '#school_out_of_hours_usage' do
    it 'returns the school out of hours usage from the breakdown' do
      expect(service.school_out_of_hours_usage).to eq(out_of_hours)
    end
  end

  describe '#annual_usage' do
    it 'calculates the benchmark out of hours usage using current tariffs' do
      usage = service.annual_usage(compare: :benchmark_school)
      expected_kwh = 175_000.0 * BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY
      expect(usage.kwh).to be_within(0.01).of(expected_kwh)
      expect(usage.percent).to eq(BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
      expect(usage.gbp).to be_within(0.01).of(expected_kwh * 0.10)
      expect(usage.co2).to be_within(0.01).of(expected_kwh * 0.2)
    end

    it 'calculates the exemplar out of hours usage' do
      usage = service.annual_usage(compare: :exemplar_school)
      expected_kwh = 175_000.0 * BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY
      expect(usage.kwh).to be_within(0.01).of(expected_kwh)
      expect(usage.percent).to eq(BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
    end
  end

  describe '#estimated_savings' do
    it 'calculates the savings versus the benchmark using current tariffs' do
      savings = service.estimated_savings(versus: :benchmark_school)
      expected_kwh = 100_000.0 - (175_000.0 * BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
      expect(savings.kwh).to be_within(0.01).of(expected_kwh)
      expect(savings.gbp).to be_within(0.01).of(expected_kwh * 0.10)
      expect(savings.co2).to be_within(0.01).of(expected_kwh * 0.2)
    end

    it 'calculates the savings versus the exemplar' do
      savings = service.estimated_savings(versus: :exemplar_school)
      expected_kwh = 100_000.0 - (175_000.0 * BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
      expect(savings.kwh).to be_within(0.01).of(expected_kwh)
    end
  end

  describe '#comparison' do
    it 'builds a comparison of the school out of hours kwh against benchmark schools' do
      comparison = service.comparison
      expect(comparison.school_value).to eq(100_000.0)
      expect(comparison.benchmark_value)
        .to be_within(0.01).of(175_000.0 * BenchmarkMetrics::BENCHMARK_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
      expect(comparison.exemplar_value)
        .to be_within(0.01).of(175_000.0 * BenchmarkMetrics::EXEMPLAR_OUT_OF_HOURS_USE_PERCENT_ELECTRICITY)
      expect(comparison.unit).to eq(:kwh)
    end
  end
end
