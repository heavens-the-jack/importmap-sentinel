module Importmap
  module Sentinel
    module Shim
      SOURCE = File.read(File.expand_path("shim.js", __dir__)).freeze
    end
  end
end
