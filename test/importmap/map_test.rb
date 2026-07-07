require "test_helper"

class Importmap::MapTest < Minitest::Test
  def setup
    @map = Importmap::Map.new
  end

  def test_pin_with_candidates_stores_them
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    assert_equal [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ], @map.sentinel_candidates["lit"]
  end

  def test_pin_with_candidates_uses_first_as_default_path
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    assert_equal "https://cdn.jsdelivr.net/npm/lit@3/index.js", @map.packages["lit"].path
  end

  def test_pin_without_candidates_works_as_before
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    assert_equal "https://cdn.jsdelivr.net/npm/react@18/index.js", @map.packages["react"].path
    assert_empty @map.sentinel_candidates
  end

  def test_pin_with_candidates_and_explicit_to_uses_to_as_path
    @map.pin "lit", to: "https://esm.sh/lit@3", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]

    assert_equal "https://esm.sh/lit@3", @map.packages["lit"].path
  end

  def test_sentinel_candidates_is_empty_by_default
    assert_empty @map.sentinel_candidates
  end

  def test_pin_with_hash_candidates_uses_url_as_default_path
    @map.pin "lit", candidates: [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    assert_equal "https://cdn.jsdelivr.net/npm/lit@3/index.js", @map.packages["lit"].path
  end

  def test_pin_with_hash_candidates_stores_them_unchanged
    candidates = [
      { url: "https://cdn.jsdelivr.net/npm/lit@3/index.js", integrity: "sha384-aaa" },
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]
    @map.pin "lit", candidates: candidates

    assert_equal candidates, @map.sentinel_candidates["lit"]
  end

  def test_pin_with_mixed_string_and_hash_candidates_uses_first_entrys_url
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" }
    ]

    assert_equal "https://cdn.jsdelivr.net/npm/lit@3/index.js", @map.packages["lit"].path
  end

  def test_pin_with_hash_first_and_string_second_candidate_uses_hash_url
    @map.pin "lit", candidates: [
      { url: "https://esm.sh/lit@3", integrity: "sha384-bbb" },
      "https://cdn.jsdelivr.net/npm/lit@3/index.js"
    ]

    assert_equal "https://esm.sh/lit@3", @map.packages["lit"].path
  end

  def test_mixed_pins_coexist
    @map.pin "lit", candidates: [
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ]
    @map.pin "react", to: "https://cdn.jsdelivr.net/npm/react@18/index.js"

    assert_includes @map.sentinel_candidates, "lit"
    refute_includes @map.sentinel_candidates, "react"
    assert_includes @map.packages, "lit"
    assert_includes @map.packages, "react"
  end
end
