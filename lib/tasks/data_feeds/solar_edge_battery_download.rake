# frozen_string_literal: true

BATTERY_READING_TYPES = %i[state_of_energy remaining_energy charge_energy discharge_energy].freeze

namespace :data_feeds do
  desc 'Reload Solar PV data from Sheffield'
  task :solar_edge_battery_download, %i[school_slug start_date end_date] => :environment do |_t, args| # rubocop:disable Metrics/BlockLength
    start_date = Date.parse(args[:start_date])
    end_date = Date.parse(args[:end_date])
    CSV.open("/tmp/#{args[:school_slug]}-battery-data-#{args[:start_date]}.csv", 'w') do |csv|
      csv << (['School', 'Site Id', 'Serial Number', 'Date', 'Reading Type'] + (1..96).map { |i| "HH#{i}" })

      SolarEdgeInstallation.consented.where(school: School.find(args[:school_slug])).find_each do |installation|
        installation.refresh_api_tokens!
        site_api = installation.site_api!
        download_site(csv, installation, start_date, end_date, site_api)
      end
    end
  end

  def download_site(csv, installation, start_date, end_date, site_api)
    readings = site_api.production(start_date:, end_date:, granularity: :quarter_hour)
    save_readings(csv, installation, :production, nil, readings)

    export_meter = installation.solar_edge_serial_number(:exported_solar_pv)
    readings = site_api.export_energy(serial_number: export_meter, start_date:, end_date:, granularity: :quarter_hour)
    save_readings(csv, installation, :exported_solar_pv, export_meter, readings)

    batteries = site_api.inventory(types: 'BATTERY')
    batteries.each do |battery|
      BATTERY_READING_TYPES.each do |reading_type|
        readings = site_api.send(reading_type, serial_number: battery['serialNumber'],
                                               start_date:,
                                               end_date:)
        save_readings(csv, installation, reading_type, battery['serialNumber'], readings)
      end
    rescue StandardError => e
      puts "Error: #{installation.site_id}, #{e}"
    end
  end

  def save_readings(csv, installation, reading_type, battery, readings)
    readings.each do |date, array_x96|
      csv << ([
        installation.school.name,
        installation.site_id,
        battery,
        date,
        reading_type
      ] + array_x96)
    end
  end
end
