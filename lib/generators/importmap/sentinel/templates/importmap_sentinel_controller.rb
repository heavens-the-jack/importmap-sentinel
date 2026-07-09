class ImportmapSentinelController < ApplicationController
  rate_limit to: 10, within: 1.minute, only: :report_failure

  def report_failure
    Importmap::Sentinel::FailureReporter.new.report(candidate_url_values)
    head :no_content
  end

  private

  def candidate_url_values
    JSON.parse(params[:candidate_urls].to_s).values
  rescue JSON::ParserError
    []
  end
end
