# Changelog

## [0.1.0] - 2026-06-17

### Added

- `candidates:` option for the `pin` DSL in `config/importmap.rb`
- `Importmap::Sentinel::HealthChecker` — probes CDN URLs via HEAD request
- `Importmap::Sentinel::Resolver` — selects the first alive URL from candidates
- `javascript_importmap_tags_with_fallback` view helper for Rails layouts
- Backward-compatible with existing `pin "name", to: "url"` usage
