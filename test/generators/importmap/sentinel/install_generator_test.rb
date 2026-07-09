require "test_helper"
require "rails/generators"
require "rails/generators/test_case"
require "generators/importmap/sentinel/install_generator"
require "fileutils"
require "tmpdir"

class Importmap::Sentinel::InstallGeneratorTest < Rails::Generators::TestCase
  tests Importmap::Sentinel::InstallGenerator
  destination File.join(Dir.tmpdir, "importmap_sentinel_install_generator_test")

  setup :prepare_destination

  def setup
    super
    FileUtils.mkdir_p(File.join(destination_root, "config"))
    File.write(File.join(destination_root, "config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  def test_creates_the_controller_with_rate_limiting
    run_generator

    assert_file "app/controllers/importmap_sentinel_controller.rb" do |content|
      assert_match(/class ImportmapSentinelController < ApplicationController/, content)
      assert_match(/rate_limit/, content)
      assert_match(/def report_failure/, content)
      assert_match(/Importmap::Sentinel::FailureReporter\.new\.report/, content)
    end
  end

  def test_adds_the_report_failure_route
    run_generator

    assert_file "config/routes.rb", /post "importmap_sentinel\/report_failure", to: "importmap_sentinel#report_failure"/
  end
end
