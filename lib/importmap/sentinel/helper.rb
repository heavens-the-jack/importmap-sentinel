require "active_support/core_ext/string/output_safety"

module Importmap
  module Sentinel
    module Helper
      def javascript_importmap_tags_with_fallback(
        entry_point = "application",
        map: Rails.application.importmap,
        checker: Importmap::Sentinel::HealthChecker.new
      )
        normal_imports = JSON.parse(map.to_json(resolver: self))["imports"]

        resolver      = Importmap::Sentinel::Resolver.new(map, checker: checker)
        cdn_overrides = resolver.resolve.select { |name, _| map.sentinel_candidates[name]&.any? }

        merged_json = JSON.generate({ "imports" => normal_imports.merge(cdn_overrides) })

        safe_join [
          javascript_inline_importmap_tag(merged_json),
          javascript_importmap_module_preload_tags(map, entry_point: entry_point),
          javascript_import_module_tag(entry_point)
        ], "\n"
      end
    end
  end
end
