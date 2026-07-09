require "net/http"
require "uri"

module Importmap
  module Sentinel
    class HealthChecker
      DEFAULT_TIMEOUT = 3

      def initialize(timeout: DEFAULT_TIMEOUT, reporter: FailureReporter.new)
        @timeout = timeout
        @reporter = reporter
      end

      def alive?(url)
        return false if @reporter.reported?(url)

        head_request(url).code.to_i < 400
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
    end
  end
end
