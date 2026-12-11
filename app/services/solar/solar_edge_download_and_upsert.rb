# frozen_string_literal: true

module Solar
  class SolarEdgeDownloadAndUpsert < BaseDownloadAndUpsert
    def initialize(
      installation:,
      start_date:,
      end_date:,
      reload: false
    )
      super(start_date: start_date, end_date: end_date, installation: installation)
      @reload = reload
    end

    def download_and_upsert
      # refresh local copy of metadata when loading for v2
      SolarEdgeService.new(@installation).update_information if @installation.consented?

      return unless @installation.monitoring_active?

      SolarEdgeUpserter.new(installation: @installation, readings: all_meter_data, import_log: import_log).perform
    end

    def job
      :solar_edge
    end

    protected

    def latest_reading
      @installation.latest_reading
    end

    private

    def log_perform_start
      count = @readings.count { |meter_type, details| details[:readings].any? }
      Rails.logger.info "Upserting readings for #{count} meters for #{@installation.display_name}"
    end

    def start_date_for_meter(meter_type = :electricity)
      return @installation.earliest_available_data if @reload

      latest_reading = @installation.latest_reading(meter_type)
      if @requested_start_date
        @requested_start_date
      elsif latest_reading.nil?
        @installation.earliest_available_data
      else
        latest_reading + 1.day
      end
    end

    def all_meter_data
      {
        solar_pv: { readings: solar_pv_readings },
        exported_solar_pv: { readings: exported_solar_pv_readings },
        electricity: { readings: electricity_readings }
      }
    end

    def solar_pv_readings
      return {} unless @installation.can_load_meter?(:solar_pv)

      start_date = start_date_for_meter(:solar_pv)
      return {} if start_date > end_date

      site_api.production(start_date:, end_date:)
    end

    def exported_solar_pv_readings
      start_date = start_date_for_meter(:exported_solar_pv)
      return {} if start_date > end_date

      with_active_meter(:exported_solar_pv) do |serial_number|
        site_api.export_energy(serial_number:,
                               start_date:,
                               end_date:)
      end
    end

    def electricity_readings
      start_date = start_date_for_meter(:electricity)
      return {} if start_date > end_date

      with_active_meter(:electricity) do |serial_number|
        site_api.import_energy(serial_number:,
                               start_date:,
                               end_date:)
      end
    end

    def with_active_meter(meter_type)
      return {} unless @installation.can_load_meter?(meter_type)

      yield @installation.solar_edge_serial_number(meter_type)
    end

    def site_api
      @site_api ||= @installation.site_api!
    end
  end
end
