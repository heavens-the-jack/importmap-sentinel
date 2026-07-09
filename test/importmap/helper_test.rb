require "test_helper"

class Importmap::Sentinel::HelperTest < Minitest::Test
  class FakeView
    include Importmap::Sentinel::Helper
    include ActionView::Helpers::TagHelper

    def path_to_asset(path)
      "/assets/#{path}"
    end

    def request
      nil
    end

    def javascript_inline_importmap_tag(json)
      %(<script type="importmap">#{json}</script>)
    end

    def safe_join(array, sep = "")
      array.join(sep)
    end
  end

  def setup
    @map     = Importmap::Map.new
    @checker = Importmap::Sentinel::HealthChecker.new
    @view    = FakeView.new
  end

  def test_generates_script_tag_with_importmap_type
    @map.pin "lit", to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"

    output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

    assert_includes output, "<script"
    assert_includes output, 'type="importmap"'
    assert_includes output, "</script>"
  end

  def test_output_contains_imports_key
    @map.pin "lit", to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"

    output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

    assert_includes output, '"imports"'
  end

  def test_output_contains_resolved_url
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      output   = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
      json_str = output[/<script type="importmap">(.*?)<\/script>/m, 1]

      assert_includes json_str, "https://esm.sh/lit@3"
      refute_includes json_str, "https://cdn.jsdelivr.net/npm/lit@3/index.js"
    end
  end

  def test_output_is_valid_importmap_json
    @map.pin "lit",   to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    output   = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
    json_str = output[/<script type="importmap">(.*?)<\/script>/m, 1]
    parsed   = JSON.parse(json_str)

    assert_equal %w[lit react].sort, parsed["imports"].keys.sort
  end

  def test_local_asset_path_is_resolved_through_resolver
    @map.pin "application"

    output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
    json_str = output[/<script type="importmap">(.*?)<\/script>/m, 1]
    parsed   = JSON.parse(json_str)

    assert_equal "/assets/application.js", parsed["imports"]["application"]
  end

  def test_output_contains_module_preload_and_entry_point_tags
    @map.pin "application"

    output = @view.javascript_importmap_tags_with_fallback("application", map: @map, checker: @checker)

    assert_includes output, '<link rel="modulepreload" href="/assets/application.js">'
    assert_includes output, '<script type="module"'
    assert_includes output, 'import "application"'
  end

  def test_entry_point_tag_has_onerror_reporting_hook
    @map.pin "application"

    output = @view.javascript_importmap_tags_with_fallback("application", map: @map, checker: @checker)

    assert_includes output, 'onerror="ImportmapSentinel.reportEntryFailure(event, &quot;application&quot;)"'
  end

  def test_output_contains_integrity_section_for_candidates
    @map.pin "lit", candidates: [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      output   = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
      json_str = output[/<script type="importmap">(.*?)<\/script>/m, 1]
      parsed   = JSON.parse(json_str)

      assert_equal({ "https://esm.sh/lit@3" => "sha384-bbb" }, parsed["integrity"])
    end
  end

  def test_output_omits_integrity_key_when_no_integrity_present
    @map.pin "lit", to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"

    output   = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
    json_str = output[/<script type="importmap">(.*?)<\/script>/m, 1]
    parsed   = JSON.parse(json_str)

    refute parsed.key?("integrity")
  end

  def test_output_contains_candidate_urls_json_when_candidates_present
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

      assert_includes output, 'data-importmap-sentinel-candidates="true"'
      json_str = output[/data-importmap-sentinel-candidates="true">(.*?)<\/script>/m, 1]
      assert_equal({ "lit" => "https://esm.sh/lit@3" }, JSON.parse(json_str))
    end
  end

  def test_output_omits_candidate_urls_tag_when_no_candidates
    @map.pin "lit", to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"

    output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

    refute_includes output, 'data-importmap-sentinel-candidates="true"'
  end

  def test_output_contains_shim_script
    @map.pin "lit", to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"

    output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

    assert_includes output, "window.ImportmapSentinel"
    assert_includes output, "reportEntryFailure"
  end

  def test_module_preload_tag_uses_resolved_candidate_url_not_dead_first_candidate
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

      assert_includes output, '<link rel="modulepreload" href="https://esm.sh/lit@3">'
      refute_includes output, '<link rel="modulepreload" href="https://cdn.jsdelivr.net/npm/lit@3/index.js">'
    end
  end

  def test_module_preload_tag_includes_integrity_for_resolved_candidate
    @map.pin "lit", candidates: [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    alive = { "https://cdn.jsdelivr.net/npm/lit@3/index.js" => false, "https://esm.sh/lit@3" => true }
    @checker.stub(:alive?, ->(url) { alive[url] }) do
      output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)

      assert_includes output, 'href="https://esm.sh/lit@3" integrity="sha384-bbb"'
    end
  end
end
