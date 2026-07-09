require "rails/generators/base"

module Importmap
  module Sentinel
    class InstallGenerator < ::Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Creates a controller and route for the importmap-sentinel failure-report endpoint"

      def create_controller
        template "importmap_sentinel_controller.rb", "app/controllers/importmap_sentinel_controller.rb"
      end

      def add_route
        route 'post "importmap_sentinel/report_failure", to: "importmap_sentinel#report_failure"'
      end
    end
  end
end
