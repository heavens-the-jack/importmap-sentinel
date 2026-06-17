require "importmap/map"

module Importmap
  module Sentinel
    module Map
      def pin(name, to: nil, preload: true, integrity: true, candidates: [])
        @sentinel_candidates ||= {}
        if candidates.any?
          @sentinel_candidates[name] = candidates
          super(name, to: to || candidates.first, preload: preload, integrity: integrity)
        else
          super(name, to: to, preload: preload, integrity: integrity)
        end
      end

      def sentinel_candidates
        @sentinel_candidates ||= {}
      end
    end
  end
end

Importmap::Map.prepend(Importmap::Sentinel::Map)
