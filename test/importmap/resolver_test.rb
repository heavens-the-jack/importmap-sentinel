require "test_helper"

class Importmap::Sentinel::ResolverTest < Minitest::Test
  def setup
    @map     = Importmap::Map.new
    @checker = Importmap::Sentinel::HealthChecker.new
  end

  def test_resolves_to_first_alive_candidate
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal "https://esm.sh/lit@3", resolver.resolve["lit"]
    end
  end

  def test_resolves_to_first_candidate_when_all_alive
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    @checker.stub(:alive?, ->(_url) { true }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal "https://cdn.jsdelivr.net/npm/lit@3/index.js", resolver.resolve["lit"]
    end
  end

  def test_falls_back_to_first_candidate_when_all_dead
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    @checker.stub(:alive?, ->(_url) { false }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal "https://cdn.jsdelivr.net/npm/lit@3/index.js", resolver.resolve["lit"]
    end
  end

  def test_resolves_regular_pin_without_candidates
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
    assert_equal "https://cdn.jsdelivr.net/npm/react@18/index.js", resolver.resolve["react"]
  end

  def test_resolves_mixed_pins
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    @checker.stub(:alive?, ->(url) { url.include?("esm.sh") }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      result = resolver.resolve
      assert_equal "https://esm.sh/lit@3",                        result["lit"]
      assert_equal "https://cdn.jsdelivr.net/npm/react@18/index.js", result["react"]
    end
  end

  def test_resolve_returns_all_packages
    @map.pin "lit",   candidates: ["https://cdn.jsdelivr.net/npm/lit@3/index.js", "https://esm.sh/lit@3"]
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    @checker.stub(:alive?, ->(_url) { true }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal %w[lit react].sort, resolver.resolve.keys.sort
    end
  end

  def test_to_importmap_json_returns_valid_json
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    @checker.stub(:alive?, ->(_url) { true }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      parsed = JSON.parse(resolver.to_importmap_json)
      assert_equal({ "imports" => { "lit" => "https://cdn.jsdelivr.net/npm/lit@3/index.js" } }, parsed)
    end
  end

  def test_resolves_hash_candidates_to_alive_url
    @map.pin "lit", candidates: [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal "https://esm.sh/lit@3", resolver.resolve["lit"]
    end
  end

  def test_resolve_integrity_returns_integrity_for_resolved_url
    @map.pin "lit", candidates: [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal({ "https://esm.sh/lit@3" => "sha384-bbb" }, resolver.resolve_integrity)
    end
  end

  def test_resolve_integrity_falls_back_to_first_candidate_when_all_dead
    @map.pin "lit", candidates: [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    @checker.stub(:alive?, ->(_url) { false }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_equal({ "https://cdn.jsdelivr.net/npm/lit@3/index.js" => "sha384-aaa" }, resolver.resolve_integrity)
    end
  end

  def test_resolve_integrity_omits_packages_resolved_to_string_candidate
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => true, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      assert_empty resolver.resolve_integrity
    end
  end

  def test_resolve_integrity_omits_regular_pins_without_candidates
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
    assert_empty resolver.resolve_integrity
  end

  def test_to_importmap_json_includes_resolved_url
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      resolver = Importmap::Sentinel::Resolver.new(@map, checker: @checker)
      parsed = JSON.parse(resolver.to_importmap_json)
      assert_equal "https://esm.sh/lit@3", parsed["imports"]["lit"]
    end
  end
end
