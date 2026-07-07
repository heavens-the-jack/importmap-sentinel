require "json"

module Importmap
  module Sentinel
    class Resolver
      def initialize(map, checker: HealthChecker.new)
        @map = map
        @checker = checker
      end

      def resolve
        resolved_candidates.transform_values { |candidate| candidate[:url] }
      end

      def resolve_integrity
        resolved_candidates.each_with_object({}) do |(_, candidate), integrity|
          integrity[candidate[:url]] = candidate[:integrity] if candidate[:integrity]
        end
      end

      def to_importmap_json
        JSON.generate({ "imports" => resolve })
      end

      private

      def resolved_candidates
        @resolved_candidates ||= @map.packages.each_with_object({}) do |(name, mapped_file), resolved|
          candidates = @map.sentinel_candidates[name]
          resolved[name] = if candidates&.any?
            normalized = candidates.map { |candidate| normalize(candidate) }
            normalized.find { |candidate| @checker.alive?(candidate[:url]) } || normalized.first
          else
            { url: mapped_file.path, integrity: nil }
          end
        end
      end

      def normalize(candidate)
        candidate.is_a?(Hash) ? { url: candidate[:url], integrity: candidate[:integrity] } : { url: candidate, integrity: nil }
      end
    end
  end
end
