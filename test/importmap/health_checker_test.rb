require "test_helper"

class Importmap::Sentinel::HealthCheckerTest < Minitest::Test
  def setup
    @checker = Importmap::Sentinel::HealthChecker.new
  end

  def test_alive_returns_true_for_2xx_response
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "200"

    @checker.stub(:head_request, mock_response) do
      assert @checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end

    mock_response.verify
  end

  def test_alive_returns_true_for_3xx_response
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "301"

    @checker.stub(:head_request, mock_response) do
      assert @checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end

    mock_response.verify
  end

  def test_alive_returns_false_for_4xx_response
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "404"

    @checker.stub(:head_request, mock_response) do
      refute @checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end

    mock_response.verify
  end

  def test_alive_returns_false_for_5xx_response
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "503"

    @checker.stub(:head_request, mock_response) do
      refute @checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end

    mock_response.verify
  end

  def test_alive_returns_false_on_connection_error
    @checker.stub(:head_request, ->(_url) { raise Errno::ECONNREFUSED }) do
      refute @checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end
  end

  def test_alive_returns_false_on_timeout
    @checker.stub(:head_request, ->(_url) { raise Net::OpenTimeout }) do
      refute @checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end
  end

  def test_custom_timeout_is_applied
    checker = Importmap::Sentinel::HealthChecker.new(timeout: 10)
    assert_equal 10, checker.instance_variable_get(:@timeout)
  end

  def test_default_timeout_is_3_seconds
    assert_equal 3, @checker.instance_variable_get(:@timeout)
  end

  def test_alive_returns_false_without_hitting_network_when_reported
    reporter = Minitest::Mock.new
    reporter.expect :reported?, true, ["https://cdn.jsdelivr.net/npm/lit@3/index.js"]
    checker = Importmap::Sentinel::HealthChecker.new(reporter: reporter)

    checker.stub(:head_request, ->(_url) { raise "head_request should not be called" }) do
      refute checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end

    reporter.verify
  end

  def test_alive_checks_network_when_not_reported
    reporter = Minitest::Mock.new
    reporter.expect :reported?, false, ["https://cdn.jsdelivr.net/npm/lit@3/index.js"]
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "200"
    checker = Importmap::Sentinel::HealthChecker.new(reporter: reporter)

    checker.stub(:head_request, mock_response) do
      assert checker.alive?("https://cdn.jsdelivr.net/npm/lit@3/index.js")
    end

    reporter.verify
    mock_response.verify
  end

  def test_alive_returns_true_from_cache_without_hitting_network
    cache = ActiveSupport::Cache::MemoryStore.new
    checker = Importmap::Sentinel::HealthChecker.new(cache: cache)

    cache.write("importmap_sentinel:alive:https://esm.sh/@codemirror/state@6", true)

    checker.stub(:head_request, ->(_url) { raise "head_request should not be called" }) do
      assert checker.alive?("https://esm.sh/@codemirror/state@6")
    end
  end

  def test_alive_writes_to_cache_on_success
    cache = ActiveSupport::Cache::MemoryStore.new
    checker = Importmap::Sentinel::HealthChecker.new(cache: cache)
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "200"

    checker.stub(:head_request, mock_response) do
      assert checker.alive?("https://esm.sh/@codemirror/state@6")
    end

    assert cache.exist?("importmap_sentinel:alive:https://esm.sh/@codemirror/state@6")
    mock_response.verify
  end

  def test_alive_does_not_write_to_cache_on_failure
    cache = ActiveSupport::Cache::MemoryStore.new
    checker = Importmap::Sentinel::HealthChecker.new(cache: cache)
    mock_response = Minitest::Mock.new
    mock_response.expect :code, "503"

    checker.stub(:head_request, mock_response) do
      refute checker.alive?("https://esm.sh/@codemirror/state@6")
    end

    refute cache.exist?("importmap_sentinel:alive:https://esm.sh/@codemirror/state@6")
    mock_response.verify
  end

  def test_failure_report_takes_priority_over_success_cache
    cache = ActiveSupport::Cache::MemoryStore.new
    url = "https://esm.sh/@codemirror/state@6"

    cache.write("importmap_sentinel:alive:#{url}", true)

    reporter = Minitest::Mock.new
    reporter.expect :reported?, true, [url]
    checker = Importmap::Sentinel::HealthChecker.new(cache: cache, reporter: reporter)

    checker.stub(:head_request, ->(_url) { raise "head_request should not be called" }) do
      refute checker.alive?(url)
    end

    reporter.verify
  end

  def test_alive_cache_ttl_is_configurable
    checker = Importmap::Sentinel::HealthChecker.new(success_ttl: 600)
    assert_equal 600, checker.instance_variable_get(:@success_ttl)
  end

  def test_default_success_ttl_is_5_minutes
    assert_equal 300, @checker.instance_variable_get(:@success_ttl)
  end
end
