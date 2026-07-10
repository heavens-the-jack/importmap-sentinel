module Importmap
  module Sentinel
    class FailureReporter
      CACHE_KEY_PREFIX = "importmap_sentinel:client_reported:"
      DEFAULT_TTL = 30 # seconds

      def initialize(cache: Rails.cache, ttl: DEFAULT_TTL)
        @cache = cache
        @ttl = ttl
      end

      def report(urls)
        return unless @cache

        Array(urls).each do |url|
          @cache.write(cache_key(url), true, expires_in: @ttl)
          @cache.delete(HealthChecker::SUCCESS_CACHE_KEY_PREFIX + url)
        end
      end

      def reported?(url)
        return false unless @cache

        @cache.exist?(cache_key(url))
      end

      private

      def cache_key(url)
        "#{CACHE_KEY_PREFIX}#{url}"
      end
    end
  end
end
