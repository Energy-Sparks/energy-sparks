# frozen_string_literal: true

module EnergySparks
  # A bounded, thread-safe, per-process LRU cache for large deserialised objects
  # such as aggregated meter collections.
  #
  # Deserialising a school's meter collection from the file cache is expensive
  # (hundreds of milliseconds) and dominates chart rendering. This cache keeps a
  # deserialised instance in process memory so repeated requests (e.g. the many
  # chart XHRs on a dashboard) reuse it instead of re-reading from disk.
  #
  # Entries are validated against a cheap external +signature+ (the cache file's
  # mtime and size, see EnergySparks::FileStore#disk_signature) supplied on each
  # lookup. If another process re-aggregates or invalidates the school, the
  # signature changes and the stale in-process entry is not returned.
  #
  # The cached object is shared between requests/threads. This is safe for the
  # charting path, which reads the collection and only populates benign memoised
  # caches; it does not destructively modify the underlying data.
  class ProcessCache
    def initialize(max_entries:)
      @max_entries = max_entries
      @entries = {} # key => [signature, value], in least- to most-recently-used order
      @mutex = Mutex.new
    end

    # Returns the cached value only if it was stored with the given signature.
    def get(key, signature)
      return nil if signature.nil?

      @mutex.synchronize do
        stored_signature, value = @entries[key]
        return nil if value.nil? || stored_signature != signature

        @entries.delete(key)
        @entries[key] = [stored_signature, value] # mark as most recently used
        value
      end
    end

    def put(key, signature, value)
      return if signature.nil? || value.nil?

      @mutex.synchronize do
        @entries.delete(key)
        @entries[key] = [signature, value]
        @entries.shift while @entries.size > @max_entries
      end
    end

    def clear
      @mutex.synchronize { @entries.clear }
    end

    def size
      @mutex.synchronize { @entries.size }
    end
  end
end
