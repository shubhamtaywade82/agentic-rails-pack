# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe("TDD example executability", type: :system) do
  let(:example_root) { File.join(ROOT_DIR, "examples", "tdd", "slug") }

  it("proves the red implementation fails through Minitest assertions") do
    output, status = run_slug_example("red")

    result = [status.success?, output.include?("2 runs, 2 assertions, 2 failures"),
              output.include?("SlugTest#test_slugifies_title_cased_input"),
              output.include?("SlugTest#test_collapses_repeated_separators")]
    expect(result).to(eq([false, true, true, true]))
  end

  it("proves the green implementation passes the same contract") do
    output, status = run_slug_example("green")

    expect([
             status.success?,
             output.include?("2 runs, 2 assertions, 0 failures"),
           ]).to(eq([true, true]))
  end

  private

  def run_slug_example(phase)
    example_root = File.join(ROOT_DIR, "examples", "tdd", "slug")
    implementation_path = File.join(example_root, phase)
    test_path = File.join(example_root, "spec", "slug_test.rb")

    stdout, stderr, status = Bundler.with_unbundled_env do
      Open3.capture3(
        RbConfig.ruby,
        "-I",
        implementation_path,
        test_path,
        chdir: ROOT_DIR,
      )
    end

    [stdout + stderr, status]
  end
end
