require "net/http"
require "uri"

module Importmap
  module Sentinel
    class HealthChecker
      DEFAULT_TIMEOUT = 3
      SUCCESS_CACHE_KEY_PREFIX = "importmap_sentinel:alive:"
      DEFAULT_SUCCESS_TTL = 5 * 60 # 5 minutes

      def initialize(timeout: DEFAULT_TIMEOUT, reporter: FailureReporter.new, cache: Rails.cache, success_ttl: DEFAULT_SUCCESS_TTL)
        @timeout = timeout
        @reporter = reporter
        @cache = cache
        @success_ttl = success_ttl
      end

      def alive?(url)
        return false if @reporter.reported?(url)
        return true if @cache&.exist?(success_cache_key(url))

        result = head_request(url).code.to_i < 400
        @cache&.write(success_cache_key(url), true, expires_in: @success_ttl) if result
        result
      rescue
        false
      end

      protected

      def head_request(url)
        uri = URI.parse(url)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = (uri.scheme == "https")
        http.open_timeout = @timeout
        http.read_timeout = @timeout
        http.head(uri.request_uri)
      end

      private

      def success_cache_key(url)
        "#{SUCCESS_CACHE_KEY_PREFIX}#{url}"
      end
    end
  end
end
