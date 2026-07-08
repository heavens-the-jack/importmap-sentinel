require "test_helper"

class Importmap::Sentinel::ShimTest < Minitest::Test
  def test_source_defines_report_entry_failure_on_window
    assert_includes Importmap::Sentinel::Shim::SOURCE, "window.ImportmapSentinel"
    assert_includes Importmap::Sentinel::Shim::SOURCE, "reportEntryFailure"
  end
end
