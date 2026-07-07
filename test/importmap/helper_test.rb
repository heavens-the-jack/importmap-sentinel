require "test_helper"

class Importmap::Sentinel::HelperTest < Minitest::Test
  class FakeView
    include Importmap::Sentinel::Helper

    def path_to_asset(path)
      "/assets/#{path}"
    end

    def request
      nil
    end

    def javascript_inline_importmap_tag(json)
      %(<script type="importmap">#{json}</script>)
    end

    def javascript_importmap_module_preload_tags(map, entry_point:)
      map.preloaded_module_packages(resolver: self, entry_point: entry_point).keys
         .map { |path| %(<link rel="modulepreload" href="#{path}">) }.join("\n")
    end

    def javascript_import_module_tag(entry_point)
      %(<script type="module">import "#{entry_point}"</script>)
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
    assert_includes output, '<script type="module">import "application"</script>'
  end
end
