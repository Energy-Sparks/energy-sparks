# frozen_string_literal: true

# == Schema Information
#
# Table name: solar_edge_installations
#
#  id                      :bigint(8)        not null, primary key
#  access_token            :string
#  access_token_expires_at :datetime
#  active                  :boolean          default(TRUE), not null
#  consent_granted_at      :datetime
#  information             :json
#  mpan                    :text
#  refresh_token           :string
#  site_owner_email        :string
#  site_owner_name         :string
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  amr_data_feed_config_id :bigint(8)        not null
#  school_id               :bigint(8)        not null
#  site_id                 :text
#
# Indexes
#
#  index_solar_edge_installations_on_amr_data_feed_config_id  (amr_data_feed_config_id)
#  index_solar_edge_installations_on_school_id                (school_id)
#  index_solar_edge_installations_on_site_id                  (site_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (amr_data_feed_config_id => amr_data_feed_configs.id) ON DELETE => cascade
#  fk_rails_...  (school_id => schools.id) ON DELETE => cascade
#
# rubocop:disable-next Metrics/ClassLength
class SolarEdgeInstallation < ApplicationRecord
  belongs_to :school, inverse_of: :solar_edge_installations
  belongs_to :amr_data_feed_config

  has_many :meters, dependent: nil

  # rubocop:disable-next Rails/I18nLocaleTexts
  validates :site_id,
            presence: true,
            uniqueness: { message: 'is already associated with a school' }

  validates :site_owner_email, allow_blank: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  scope :active, -> { where(active: true) }
  scope :consented, -> { where.not(consent_granted_at: nil) }
  scope :for_active_schools, -> { joins(:school).merge(School.active) }

  SOLAR_EDGE_METER_TYPE_MAP = {
    'Production' => :solar_pv,
    'Consumption' => nil, # 'Purchased' + 'SelfConsumption'
    'SelfConsumption' => nil,
    'FeedIn' => :exported_solar_pv,
    'Purchased' => :electricity
  }.freeze

  def display_name
    site_id
  end

  def school_number
    school.urn
  end

  def meter(meter_type = :electricity)
    meters.where(meter_type:).first
  end

  def latest_reading(meter_type = :electricity)
    meter = meter(meter_type)
    return unless meter&.amr_data_feed_readings&.any?

    meter.amr_data_feed_readings.order(parsed_date: :desc).first.parsed_date
  end

  def notify_email
    school&.default_issues_admin_user&.email || 'operations@energysparks.uk'
  end

  def can_complete_setup?
    mpan.present? && consented?
  end

  def setup_complete?
    meters.any?
  end

  def consented?
    consent_granted_at.present?
  end

  def site_name
    return nil if information.blank?

    information.dig('site_details', 'name')
  end

  def site_postcode
    return nil if information.blank?

    information.dig('site_details', 'location', 'zip')
  end

  def postcode_mismatch?
    return false unless site_postcode

    site_postcode != school.postcode
  end

  def cached_meter_metadata(meter_type)
    return nil if information.blank? || information['inventory'].blank?

    information['inventory']
      .select { |item| item['meterType'] == solar_edge_meter_type(meter_type) }
      .max_by { |item| solar_edge_created_at(item) }
  end

  def solar_edge_serial_number(meter_type)
    cached_meter_metadata(meter_type)&.dig('serialNumber')
  end

  def solar_edge_meter_active?(meter_type)
    cached_meter_metadata(meter_type)&.dig('active')
  end

  def monitoring_active?
    return false if information.blank?

    information['site_details']&.dig('activationStatus') == 'ACTIVE' ||
      information.dig('site_details', 'sites', 'site', 0, 'status') == 'Active'
  end

  def first_telemetry_time
    time = information&.dig('site_details', 'firstTelemetryTime')
    return nil unless time

    DateTime.parse(time)
  end

  # SolarEdge store a maximum of one years of 15-min granularity data.
  # So use a max of a years worth of data, or earliest date available
  def earliest_available_data
    [
      first_telemetry_time&.to_date,
      1.year.ago.to_date + 1.day
    ].compact.max
  end

  # Always attempt to load solar_pv data if the local meter is active, otherwise only
  # load the import/export meters if the meters are active in both SolarEdge and in
  # EnergySparks
  def can_load_meter?(meter_type)
    return false unless consented?

    return local_meter_loadable?(:solar_pv) if meter_type == :solar_pv

    solar_edge_meter_active?(meter_type) &&
      local_meter_loadable?(meter_type)
  end

  # We expire tokens early to account for clock skew and request timing.
  def access_token_expired?
    access_token_expires_at.nil? || 60.seconds.from_now.utc >= access_token_expires_at
  end

  def site_api!
    DataFeeds::SolarEdge::SiteApi.new(site_id:, access_token: method(:current_access_token))
  end

  # We use UTC for expiry timestamp to avoid issues with BST/GMT changeover.
  def refresh_api_tokens!
    return if refresh_token.blank?

    with_lock do
      return false unless access_token_expired?

      begin
        tokens = DataFeeds::SolarEdge::Api.new.refresh_access_token(refresh_token)
        store_tokens(tokens)
      rescue StandardError => e
        # Ensure tokens are logged somewhere if there is an issue with the update
        # as the old refresh token is now invalid. Will need it to recover access.
        Rollbar.error(
          e,
          solar_edge_installation: id,
          tokens: tokens
        )
        raise
      end
    end
  end

  def credit_estimate
    return 0 unless active && consented?
    return 2 unless monitoring_active?

    2 + (2 * meters.active.count)
  end

  private

  def current_access_token
    refresh_api_tokens! if access_token_expired?
    access_token
  end

  def local_meter_loadable?(meter_type)
    meter(meter_type).blank? || meter(meter_type).active?
  end

  def solar_edge_meter_type(meter_type)
    SOLAR_EDGE_METER_TYPE_MAP.key(meter_type)
  end

  def store_tokens(tokens)
    update!(
      access_token: tokens['access_token'],
      refresh_token: tokens['refresh_token'],
      access_token_expires_at: tokens['expires_in'].to_i.seconds.from_now.utc
    )
  end

  def solar_edge_created_at(item)
    timestamp = item['createdAt']
    return Time.zone.at(0) if timestamp.blank?

    Time.iso8601(timestamp)
  rescue ArgumentError
    Time.zone.at(0)
  end
end
