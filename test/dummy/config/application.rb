require "rails/all"
require "importmap-rails"
require "importmap-sentinel"

module Dummy
  class Application < Rails::Application
    config.load_defaults 8.0
    config.eager_load = false
  end
end
