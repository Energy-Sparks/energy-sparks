# frozen_string_literal: true

require 'dashboard'

class AggregateSchoolService
  # Number of deserialised meter collections kept in process memory per worker.
  # Each collection can be tens of MB, so tune this to the available RAM (set to
  # 0 to disable the in-process cache). Only used with the file cache store.
  DEFAULT_PROCESS_CACHE_SIZE = 2

  @process_cache_mutex = Mutex.new

  def self.process_cache
    @process_cache_mutex.synchronize do
      return @process_cache if defined?(@process_cache)

      max_entries = ENV.fetch('AGGREGATED_SCHOOL_PROCESS_CACHE_SIZE', DEFAULT_PROCESS_CACHE_SIZE).to_i
      @process_cache = max_entries.positive? ? EnergySparks::ProcessCache.new(max_entries: max_entries) : nil
    end
  end

  def initialize(active_record_school, meter_collection = nil)
    @active_record_school = active_record_school
    @meter_collection = meter_collection
  end

  def meter_collection
    @meter_collection ||= aggregate_school
  end

  def aggregate_school
    process_cache = self.class.process_cache
    store = Rails.cache
    return aggregate_school_from_cache if process_cache.nil? || !store.respond_to?(:disk_signature)

    key = cache_key
    signature = store.disk_signature(key)
    cached = process_cache.get(key, signature)
    return cached unless cached.nil?

    collection = aggregate_school_from_cache
    process_cache.put(key, store.disk_signature(key), collection)
    collection
  end

  # overwrite whatever we have cached
  def cache(meter_collection)
    @meter_collection = meter_collection
    Rails.cache.write(cache_key, meter_collection)
  end

  def invalidate_cache
    Rails.cache.delete(cache_key)
  end

  # A call to `Rails.cache.exist?(cache_key)` results in the cache entry
  # being retrieved from disk and deserialised, but it is not then returned.
  #
  # The common case for us is that the meter_collection will be in the cache.
  # If it isn't, then we serve a holding page whilst the school is aggregated.
  #
  # To avoid fetching the item from disk we rely on a custom cache implementation
  # that checks for a cached file, but not expiry.
  #
  # If that method is not available, then we just fetch the item rather than calling
  # exists.
  def in_cache?
    if Rails.cache.respond_to?(:exists_on_disk?)
      Rails.cache.exists_on_disk?(cache_key)
    else
      # Fetch but do not aggregate
      @meter_collection = Rails.cache.fetch(cache_key)
      @meter_collection != nil
    end
  end

  def in_cache_or_cache_off?
    in_cache? || self.class.caching_off?
  end

  def self.caching_off?
    !Rails.application.config.action_controller.perform_caching
  end

  def self.analysis_date(meter_collection, fuel_type)
    case fuel_type&.to_sym
    when :gas
      meter_collection.aggregated_heat_meters.amr_data.end_date
    when :electricity, :storage_heater
      meter_collection.aggregated_electricity_meters.amr_data.end_date
    else
      Time.zone.today
    end
  end

  private

  def aggregate_school_from_cache
    Rails.cache.fetch(cache_key) do
      meter_collection = Amr::AnalyticsMeterCollectionFactory.new(@active_record_school).validated

      AggregateDataService.new(meter_collection).aggregate_heat_and_electricity_meters

      meter_collection
    end
  end

  def cache_key
    [@active_record_school.id, @active_record_school.name.parameterize, 'aggregated_meter_collection'].join('-')
  end
end
