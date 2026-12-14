# frozen_string_literal: true

require 'dashboard'

module Solar
  class SolarEdgeUpserter < BaseUpserter
    private

    def log_perform_start
      count = @readings.count { |_meter_type, details| details[:readings].any? }
      Rails.logger.info "Upserting readings for #{count} meters for #{@installation.display_name}"
    end

    def meter_model_attributes(_details)
      { pseudo: true, solar_edge_installation: @installation, data_source: DataSource.find_by(name: 'SolarEdge') }
    end

    def synthetic_mpan(meter_type, _details)
      Dashboard::Meter.synthetic_combined_meter_mpan_mprn_from_urn(@installation.mpan, meter_type)
    end
  end
end
