# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe("TDD example executability", type: :system) do
  let(:example_root) { File.join(ROOT_DIR, "examples", "tdd", "slug") }

  it("proves the red implementation fails through Minitest assertions") do
    output, status = run_slug_example("red")

    expect(status.success?).to(be(false), output)
    expect(output).to(include("2 runs, 2 assertions, 2 failures"))
    expect(output).to(include("SlugTest#test_slugifies_title_cased_input"))
    expect(output).to(include("SlugTest#test_collapses_repeated_separators"))
  end

  it("proves the green implementation passes the same contract") do
    output, status = run_slug_example("green")

    expect(status.success?).to(be(true), output)
    expect(output).to(include("2 runs, 2 assertions, 0 failures"))
  end

  private

  def run_slug_example(phase)
    implementation_path = File.join(example_root, phase)
    test_path = File.join(example_root, "spec", "slug_test.rb")
    clean_environment = {
      "BUNDLE_GEMFILE" => nil,
      "BUNDLE_BIN_PATH" => nil,
      "BUNDLE_WITH" => nil,
      "BUNDLE_WITHOUT" => nil,
      "RUBYOPT" => nil,
    }

    stdout, stderr, status = Open3.capture3(
      clean_environment,
      RbConfig.ruby,
      "-I",
      implementation_path,
      test_path,
      chdir: ROOT_DIR,
    )

    [stdout + stderr, status]
  end
end
