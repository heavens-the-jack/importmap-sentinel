require "rails/railtie"

module Importmap
  module Sentinel
    class Railtie < ::Rails::Railtie
      initializer "importmap_sentinel.helper" do
        ActiveSupport.on_load(:action_view) do
          include Importmap::Sentinel::Helper
        end
      end
    end
  end
end
