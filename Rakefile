require "bundler/gem_tasks"
require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.libs << "lib"
  t.test_files = FileList["test/**/*_test.rb"]
end

namespace :test do
  desc "Run JS shim tests (node:test)"
  task :js do
    sh "node --test test/js"
  end
end

task default: [:test, "test:js"]
