$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "rails"
require "action_view"
require "active_support/cache"
require "importmap-rails"
require "importmap-sentinel"

require "minitest/autorun"
require "minitest/mock"
