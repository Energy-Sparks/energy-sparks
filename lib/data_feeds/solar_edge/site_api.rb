# frozen_string_literal: true

module DataFeeds
  module SolarEdge
    # rubocop:disable-next Metrics/ClassLength
    class SiteApi < Base
      MAX_QUARTER_HOUR_PERIOD = 12.hours

      # Usage tier is 25 CPM.
      RETRY_OPTIONS = {
        retry_statuses: [429],
        max: 5,
        interval: 2.5,
        interval_randomness: 0.5,
        backoff_factor: 2
      }.freeze

      def initialize(site_id:, access_token:, stubs: nil)
        @site_id = site_id
        @access_token = access_token
        @connection = build_connection(
          url: "#{API_BASE}/sites/#{@site_id}",

          retry_options: RETRY_OPTIONS,
          stubs: stubs
        )
      end

      def details
        get('')
      end

      def inventory(types: 'METER,BATTERY')
        get('devices', { types: })
      end

      def energy(resolution: 'QUARTER_HOUR', unit: 'KWH', from: nil, to: nil)
        params = add_from_to(params: { resolution:, unit: }, from:, to:)
        get('energy', params)
      end

      # rubocop:disable-next Metrics/ParameterLists
      def meter_measurement(serial_number:, measurement: 'import-energy', resolution: 'QUARTER_HOUR', unit: 'KWH',
                            from: nil, to: nil)
        params = add_from_to(params: { resolution:, unit: }, from:, to:)
        get("meters/#{serial_number}/#{measurement}", params)
      end

      def production(start_date: nil, end_date: nil, granularity: :half_hour)
        readings = []
        windowed_request(start_date, end_date) do |from, to|
          response = energy(from:, to:)
          readings.concat(response.fetch('values'))
        end
        granularity == :half_hour ? quarter_hourly_to_half_hourly(readings) : quarter_hourly_to_quarter_hourly(readings)
      end

      def import_energy(serial_number:, start_date: nil, end_date: nil)
        meter_readings(serial_number:, start_date:, end_date:)
      end

      def export_energy(serial_number:, start_date: nil, end_date: nil, granularity: :half_hour)
        meter_readings(serial_number:, start_date:, end_date:, measurement: 'export-energy', granularity:)
      end

      # rubocop:disable-next Metrics/ParameterLists
      def storage_measurement(serial_number:, measurement: 'state-of-energy', resolution: 'QUARTER_HOUR', unit: 'KWH',
                              from: nil, to: nil)
        params = add_from_to(params: { resolution:, unit: }, from:, to:)
        get("storage/#{serial_number}/#{measurement}", params)
      end

      def state_of_energy(serial_number:, start_date: nil, end_date: nil)
        storage_readings(serial_number:, start_date:, end_date:, measurement: 'state-of-energy', unit: 'PERCENTAGE')
      end

      def remaining_energy(serial_number:, start_date: nil, end_date: nil)
        storage_readings(serial_number:, start_date:, end_date:, measurement: 'remaining-energy')
      end

      def charge_energy(serial_number:, start_date: nil, end_date: nil)
        storage_readings(serial_number:, start_date:, end_date:, measurement: 'charge-energy')
      end

      def discharge_energy(serial_number:, start_date: nil, end_date: nil)
        storage_readings(serial_number:, start_date:, end_date:, measurement: 'discharge-energy')
      end

      private

      def storage_readings(serial_number:, start_date:, end_date:, measurement:, unit: 'KWH')
        collect_readings(start_date:, end_date:, granularity: :quarter_hour) do |from, to|
          storage_measurement(serial_number:, measurement:, unit:, from:, to:)
        end
      end

      def meter_readings(serial_number:, start_date:, end_date:, measurement: 'import-energy', granularity: :half_hour)
        collect_readings(start_date:, end_date:, granularity:) do |from, to|
          meter_measurement(serial_number:, measurement:, from:, to:)
        end
      end

      def collect_readings(start_date:, end_date:, granularity:)
        readings = []
        windowed_request(start_date, end_date) do |from, to|
          response = yield(from, to)
          readings.concat(response.fetch('values'))
        end

        granularity == :half_hour ? quarter_hourly_to_half_hourly(readings) : quarter_hourly_to_quarter_hourly(readings)
      end

      def windowed_request(requested_start_date, requested_end_date, window_size: MAX_QUARTER_HOUR_PERIOD)
        from = midnight_in_europe_london(requested_start_date || Time.zone.yesterday)
        end_date = (requested_end_date || Time.zone.yesterday) + 1.day
        to = midnight_in_europe_london(end_date)

        while from < to
          window_end = [from + window_size, to].min

          yield(from, window_end)

          from = window_end
        end
      end

      def midnight_in_europe_london(date)
        date.in_time_zone('Europe/London').beginning_of_day
      end

      def add_from_to(params:, from:, to:)
        params[:from] = from.in_time_zone('Europe/London').iso8601 if from
        params[:to] = to.in_time_zone('Europe/London').iso8601 if to
        params
      end

      # Convert array of readings in 15 minute intervals to a hash of  Date => Array(48) readings
      def quarter_hourly_to_half_hourly(readings)
        readings.each_with_object(date_to_x48_hash) do |reading, result|
          timestamp = Time.iso8601(reading.fetch('timestamp'))
          index = timestamp_to_hh_index(timestamp)

          result[timestamp.to_date][index] = add_nillable(result[timestamp.to_date][index], reading['value'])
        end
      end

      # TEMPORARY
      # Convert array of readings in 15 minute intervals to a hash of Date => Array(96) readings
      #
      # rubocop:disable-next Metrics/AbcSize
      def quarter_hourly_to_quarter_hourly(readings)
        readings.each_with_object(date_to_x96_hash) do |reading, result|
          timestamp = Time.iso8601(reading.fetch('timestamp'))
          index = (timestamp.hour * 4) + (timestamp.min / 15)

          result[timestamp.to_date][index] = add_nillable(result[timestamp.to_date][index], reading['value'])
        end
      end

      def timestamp_to_hh_index(timestamp)
        (timestamp.hour * 2) + (timestamp.min / 30)
      end

      def add_nillable(first, second)
        return second if first.nil?
        return first if second.nil?

        first + second
      end

      def date_to_x48_hash
        Hash.new { |h, k| h[k] = Array.new(48, nil) }
      end

      def date_to_x96_hash
        Hash.new { |h, k| h[k] = Array.new(96, nil) }
      end

      def get(path, params = nil)
        token = @access_token.respond_to?(:call) ? @access_token.call : @access_token
        @connection.get(path, params, { 'Authorization' => "Bearer #{token}" }).body
      end
    end
  end
end
