require 'rails_helper'
require 'tmpdir'
require 'fileutils'

describe AggregateSchoolService, type: :service do
  let(:school) { create(:school) }

  let(:electricity_end_date)    { Date.new(2020, 12, 31) }
  let(:electricity_amr_data)    { double('electricity-amr-data') }

  let(:gas_end_date)            { Date.new(2019, 12, 0o1) }
  let(:gas_amr_data)            { double('gas-amr-data') }

  let(:heaters_end_date)        { Date.new(2020, 12, 0o1) }
  let(:heaters_amr_data)        { double('heaters-amr-data') }

  let(:electricity_aggregate_meter) { double('electricity-aggregated-meter') }
  let(:gas_aggregate_meter)     { double('gas-aggregated-meter') }
  let(:heaters_aggregate_meter) { double('heaters-aggregated-meter') }

  let(:meter_collection)        { double('meter-collection') }

  before do
    allow(electricity_amr_data).to receive(:end_date).and_return(electricity_end_date)
    allow(gas_amr_data).to receive(:end_date).and_return(gas_end_date)
    # allow(heaters_amr_data).to receive(:end_date).and_return(heaters_end_date)

    allow(electricity_aggregate_meter).to receive(:amr_data).and_return(electricity_amr_data)
    allow(gas_aggregate_meter).to receive(:amr_data).and_return(gas_amr_data)
    # allow(heaters_aggregate_meter).to receive(:amr_data).and_return(heaters_amr_data)

    allow(meter_collection).to receive(:aggregated_electricity_meters).and_return(electricity_aggregate_meter)
    allow(meter_collection).to receive(:aggregated_heat_meters).and_return(gas_aggregate_meter)
    # allow(meter_collection).to receive(:aggregate_meter).with(:storage_heater).and_return(heaters_aggregate_meter)
  end

  describe '.in_cache?' do
    subject(:service) { described_class.new(school) }

    include_context 'with cache'

    it 'identifies whether meter collection is in cache' do
      expect(service.in_cache?).to be(false)
      service.cache({})
      expect(service.in_cache?).to be(true)
    end
  end

  describe '#analysis_date' do
    it 'returns end date for gas' do
      expect(described_class.analysis_date(meter_collection, :gas)).to eq(gas_end_date)
    end

    it 'returns end date for electricity' do
      expect(described_class.analysis_date(meter_collection, :electricity)).to eq(electricity_end_date)
    end

    it 'returns end date for storage heaters' do
      expect(described_class.analysis_date(meter_collection, :storage_heater)).to eq(electricity_end_date)
    end

    it 'returns today otherwise' do
      expect(described_class.analysis_date(meter_collection, nil)).to eq(Time.zone.today)
      expect(described_class.analysis_date(meter_collection, :solar_pv)).to eq(Time.zone.today)
    end
  end

  describe '#aggregate_school with the file cache store' do
    subject(:service) { described_class.new(school) }

    let(:school)      { create(:school) }
    let(:cache_dir)   { Dir.mktmpdir('es_file_store') }
    let(:file_store)  { EnergySparks::FileStore.new(cache_dir) }
    let(:collection)  { { 'some' => 'data' } }
    let(:cache_key)   { service.send(:cache_key) }

    before do
      reset_process_cache
      allow(Rails).to receive(:cache).and_return(file_store)
      allow(file_store).to receive(:read_entry).and_call_original
      file_store.write(cache_key, collection)
    end

    after do
      reset_process_cache
      FileUtils.remove_entry(cache_dir)
    end

    def reset_process_cache
      return unless described_class.instance_variable_defined?(:@process_cache)

      described_class.remove_instance_variable(:@process_cache)
    end

    it 'reads from disk on the first request' do
      service.aggregate_school
      expect(file_store).to have_received(:read_entry).at_least(:once)
    end

    it 'reuses the in-process instance across requests without re-reading from disk' do
      first = service.aggregate_school
      second = described_class.new(school).aggregate_school
      expect(second).to equal(first)
      expect(file_store).to have_received(:read_entry).once
    end

    it 'reloads when the school is re-aggregated' do
      first = service.aggregate_school
      service.cache({ 'new' => 'data' })
      second = described_class.new(school).aggregate_school
      expect(second).not_to equal(first)
      expect(second).to eq({ 'new' => 'data' })
    end

    it 'reloads after the cache is invalidated' do
      first = service.aggregate_school
      service.invalidate_cache
      file_store.write(cache_key, { 'rebuilt' => 'data' })
      second = described_class.new(school).aggregate_school
      expect(second).not_to equal(first)
      expect(second).to eq({ 'rebuilt' => 'data' })
    end

    it 'falls back to reading from disk when the process cache is disabled' do
      allow(described_class).to receive(:process_cache).and_return(nil)
      service.aggregate_school
      expect(file_store).to have_received(:read_entry).at_least(:once)
    end
  end
end
