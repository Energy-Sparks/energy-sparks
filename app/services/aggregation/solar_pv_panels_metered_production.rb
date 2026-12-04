# frozen_string_literal: true

module Aggregation
  # Subclass used where we have metered generation data, but no export or
  # self-consumption. Just ensures that the generation data is padded out
  # to match the mains meter and treats entire date range as needing
  # synthetic data
  #
  # called where metered generation meter but no export or self consumption
  class SolarPvPanelsMeteredProduction < SolarPvPanels
    def initialize
      super(nil, nil)
      @real_production_data = true
    end

    private

    def create_generation_amr_data(mains_amr_data, pv_amr_data, _mpan)
      mains_amr_data.date_range.each do |date|
        next if pv_amr_data.date_exists?(date) || date > pv_amr_data.end_date

        # pad out generation data to that of mains electric meter
        # so downstream analysis doesn't need to continually test
        # for its existence
        pv_amr_data.add(date, OneDayAMRReading.zero_reading(date, 'SOL0'))
      end
    end

    def override_export_data_detail(mains_amr, pv_amr, export_amr, meter_collection, mpan)
      mains_amr.date_range.each do |date|
        next if date > pv_amr.end_date

        export_x48 = calculate_days_exported_days_data(date, meter_collection, mains_amr, pv_amr)
        export_amr.add(date, one_day_reading(mpan, date, 'SOLE', export_x48)) unless export_x48.nil?
      end
    end

    # rubocop:disable-next Metrics/ParameterLists
    def calculate_self_consumption_data(mains_amr, pv_amr, export_amr, self_consumption_amr, meter_collection, mpan)
      mains_amr.date_range.each do |date|
        next if date > pv_amr.end_date

        self_consume_x48 = calculate_days_self_consumption_days_data(date, meter_collection, mains_amr, pv_amr)
        next if self_consume_x48.nil?

        exported_x48 = export_amr.one_days_data_x48(date)
        generated_x48 = pv_amr.one_days_data_x48(date)
        self_consume_x48 = normalise_self_consumption(self_consume_x48, exported_x48, generated_x48)
        self_consumption_amr.add(date, one_day_reading(mpan, date, 'SOLO', self_consume_x48))
      end
    end

    def synthetic_data?(_date, _type)
      true
    end
  end
end
