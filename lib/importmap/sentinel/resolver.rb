require "json"

module Importmap
  module Sentinel
    class Resolver
      def initialize(map, checker: HealthChecker.new)
        @map = map
        @checker = checker
      end

      def resolve
        @map.packages.each_with_object({}) do |(name, mapped_file), resolved|
          candidates = @map.sentinel_candidates[name]
          resolved[name] = if candidates&.any?
            candidates.find { |url| @checker.alive?(url) } || candidates.first
          else
            mapped_file.path
          end
        end
      end

      def to_importmap_json
        JSON.generate({ "imports" => resolve })
      end
    end
  end
end
