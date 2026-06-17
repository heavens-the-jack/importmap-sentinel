require "active_support/core_ext/string/output_safety"

module Importmap
  module Sentinel
    module Helper
      def javascript_importmap_tags_with_fallback(
        map: Rails.application.importmap,
        checker: Importmap::Sentinel::HealthChecker.new
      )
        resolver = Importmap::Sentinel::Resolver.new(map, checker: checker)
        content_tag(:script, resolver.to_importmap_json.html_safe, type: "importmap")
      end
    end
  end
end
