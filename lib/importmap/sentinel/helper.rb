require "active_support/core_ext/string/output_safety"

module Importmap
  module Sentinel
    module Helper
      def javascript_importmap_tags_with_fallback(
        entry_point = "application",
        map: Rails.application.importmap,
        checker: Importmap::Sentinel::HealthChecker.new
      )
        normal_map = JSON.parse(map.to_json(resolver: self))

        resolver      = Importmap::Sentinel::Resolver.new(map, checker: checker)
        cdn_overrides = resolver.resolve.select { |name, _| map.sentinel_candidates[name]&.any? }

        cdn_integrity = resolver.resolve_integrity
        merged = { "imports" => normal_map["imports"].merge(cdn_overrides) }
        merged_integrity = (normal_map["integrity"] || {}).merge(cdn_integrity)
        merged["integrity"] = merged_integrity unless merged_integrity.empty?

        tags = [
          sentinel_shim_tag,
          javascript_inline_importmap_tag(JSON.generate(merged)),
          (sentinel_candidate_urls_tag(cdn_overrides) if cdn_overrides.any?),
          sentinel_module_preload_tags(map, entry_point, cdn_overrides, cdn_integrity),
          sentinel_entry_point_tag(entry_point)
        ].compact

        safe_join(tags, "\n")
      end

      private

      def sentinel_module_preload_tags(map, entry_point, cdn_overrides, cdn_integrity)
        packages = map.preloaded_module_packages(resolver: self, entry_point: entry_point, cache_key: entry_point)

        tags = packages.map do |resolved_path, package|
          href      = cdn_overrides[package.name] || resolved_path
          integrity = cdn_overrides.key?(package.name) ? cdn_integrity[href] : package.integrity

          tag.link(rel: "modulepreload", href: href, integrity: integrity, nonce: request&.content_security_policy_nonce)
        end

        safe_join(tags, "\n")
      end

      def sentinel_shim_tag
        tag.script(
          Importmap::Sentinel::Shim::SOURCE.html_safe,
          nonce: request&.content_security_policy_nonce
        )
      end

      def sentinel_candidate_urls_tag(cdn_overrides)
        tag.script(
          JSON.generate(cdn_overrides).html_safe,
          type: "application/json",
          nonce: request&.content_security_policy_nonce,
          data: { importmap_sentinel_candidates: true }
        )
      end

      def sentinel_entry_point_tag(entry_point)
        tag.script(
          %(import "#{entry_point}").html_safe,
          type: "module",
          onerror: "ImportmapSentinel.reportEntryFailure(event, #{JSON.generate(entry_point)})",
          nonce: request&.content_security_policy_nonce
        )
      end
    end
  end
end
