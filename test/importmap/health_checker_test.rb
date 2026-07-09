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
end
