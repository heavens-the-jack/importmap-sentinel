require "test_helper"

class Importmap::Sentinel::HelperTest < Minitest::Test
  class FakeView
    include Importmap::Sentinel::Helper

    def content_tag(tag, content, attrs = {})
      attr_str = attrs.map { |k, v| " #{k}=\"#{v}\"" }.join
      "<#{tag}#{attr_str}>#{content}</#{tag}>"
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
      output = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
      assert_includes output, "https://esm.sh/lit@3"
      refute_includes output, "https://cdn.jsdelivr.net/npm/lit@3/index.js"
    end
  end

  def test_output_is_valid_importmap_json
    @map.pin "lit",   to: "https://cdn.jsdelivr.net/npm/lit@3/index.js"
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    output   = @view.javascript_importmap_tags_with_fallback(map: @map, checker: @checker)
    json_str = output[/<script[^>]*>(.*?)<\/script>/m, 1]
    parsed   = JSON.parse(json_str)

    assert_equal %w[lit react].sort, parsed["imports"].keys.sort
  end
end
