require "rake"

RSpec.describe "reports:daily Rake task" do
  it "passes the period argument to the report generator" do
    previous_application = Rake.application
    calls = []

    begin
      Rake.application = Rake::Application.new
      Rake.application.init
      dsl = Object.new.extend(Rake::DSL)
      dsl.instance_eval do
        namespace :reports do
          task :daily, [:period] do |_task, args|
            calls << args[:period]
          end
        end
      end

      Rake::Task["reports:daily"].invoke("2026-12")

      expect(calls).to eq(["2026-12"])
    ensure
      Rake.application = previous_application
    end
  end
end
