require_relative "lib/importmap/sentinel/version"

Gem::Specification.new do |spec|
  spec.name        = "importmap-sentinel"
  spec.version     = Importmap::Sentinel::VERSION
  spec.authors     = ["Jack.G.Mutsuen"]
  spec.email       = ["heavens.the.jack@gmail.com"]

  spec.summary     = "CDN fallback management for importmap-rails"
  spec.description = "Automatically selects healthy CDN URLs for importmap-rails by monitoring CDN availability in the background."
  spec.homepage    = "https://github.com/heavens-the-jack/importmap-sentinel"
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata = {
    "homepage_uri"          => spec.homepage,
    "source_code_uri"       => spec.homepage,
    "changelog_uri"         => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }

  spec.files = Dir.glob("lib/**/*", File::FNM_DOTMATCH).reject { |f| File.directory?(f) } +
               %w[importmap-sentinel.gemspec Rakefile README.md LICENSE.txt CHANGELOG.md]

  spec.require_paths = ["lib"]

  spec.add_dependency "importmap-rails", ">= 2.0"
  spec.add_dependency "railties", ">= 7.0"
end
