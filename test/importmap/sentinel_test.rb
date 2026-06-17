require "test_helper"

class Importmap::SentinelTest < Minitest::Test
  def test_version
    assert_equal "0.1.0", Importmap::Sentinel::VERSION
  end

  def test_railtie_exists
    assert defined?(Importmap::Sentinel::Railtie)
  end
end
