require_relative "lib/importmap/sentinel/version"

Gem::Specification.new do |spec|
  spec.name        = "importmap-sentinel"
  spec.version     = Importmap::Sentinel::VERSION
  spec.authors     = ["Gen"]
  spec.email       = ["gents@arckk.net"]

  spec.summary     = "CDN fallback management for importmap-rails"
  spec.description = "Automatically selects healthy CDN URLs for importmap-rails by monitoring CDN availability in the background."
  spec.homepage    = "https://github.com/gen/importmap-sentinel"
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.1.0"

  spec.files = Dir.glob("{lib,test}/**/*", File::FNM_DOTMATCH).reject { |f| File.directory?(f) } +
               %w[importmap-sentinel.gemspec Gemfile Rakefile README.md]

  spec.require_paths = ["lib"]

  spec.add_dependency "importmap-rails", ">= 2.0"
  spec.add_dependency "railties", ">= 7.0"
end
