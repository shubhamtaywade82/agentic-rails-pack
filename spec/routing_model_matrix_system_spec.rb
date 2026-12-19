# frozen_string_literal: true

require "yaml"

RSpec.describe "RoutingModelMatrixSystem" do
  ROOT_f1f629 = File.expand_path("..", __dir__)

  it "matrix is not a ranking system" do
    config = YAML.safe_load(
      File.read(File.join(ROOT_f1f629, "router", "ROUTING_MODEL_MATRIX.yml"), encoding: "UTF-8"),
      permitted_classes: [], aliases: false
    )

    expect(config.fetch("models")).to be_empty
    expect(config.fetch("controls").fetch("descriptive_comparison_only")).to be true
    expect(config.fetch("controls").fetch("do_not_compare_unexecuted_models")).to be true
  end

  it "schema exists" do
    expect(File.file?(File.join(ROOT_f1f629, "docs", "ROUTING_MODEL_MATRIX_SCHEMA.md"))).to be true
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_f1f629, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_model_matrix_system_test.rb")
  end
end
