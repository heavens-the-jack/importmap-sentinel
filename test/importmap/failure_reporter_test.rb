require "test_helper"

class Importmap::Sentinel::FailureReporterTest < Minitest::Test
  def setup
    @cache    = ActiveSupport::Cache::MemoryStore.new
    @reporter = Importmap::Sentinel::FailureReporter.new(cache: @cache)
  end

  def test_reported_is_false_before_any_report
    refute @reporter.reported?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
  end

  def test_report_marks_url_as_reported
    @reporter.report("https://cdn.jsdelivr.net/npm/lit@3/index.js")

    assert @reporter.reported?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
  end

  def test_report_accepts_multiple_urls
    @reporter.report([
      "https://cdn.jsdelivr.net/npm/lit@3/index.js",
      "https://esm.sh/lit@3"
    ])

    assert @reporter.reported?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    assert @reporter.reported?("https://esm.sh/lit@3")
  end

  def test_report_does_not_mark_unrelated_urls
    @reporter.report("https://cdn.jsdelivr.net/npm/lit@3/index.js")

    refute @reporter.reported?("https://esm.sh/lit@3")
  end

  def test_without_a_configured_cache_reported_is_always_false
    reporter = Importmap::Sentinel::FailureReporter.new(cache: nil)
    reporter.report("https://cdn.jsdelivr.net/npm/lit@3/index.js")

    refute reporter.reported?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
  end

  def test_report_deletes_success_cache_for_reported_url
    url = "https://esm.sh/@codemirror/state@6"
    @cache.write(Importmap::Sentinel::HealthChecker::SUCCESS_CACHE_KEY_PREFIX + url, true)

    @reporter.report(url)

    refute @cache.exist?(Importmap::Sentinel::HealthChecker::SUCCESS_CACHE_KEY_PREFIX + url)
  end
end
