RSpec.describe "domain method property fragment from handbook fence 89" do
  it "detects a meaningful changed result" do
    items = [1, 2, 3]
    calculator = Object.new
    def calculator.total(values)
      values.sum
    end
    expected_total = 6

    fragment_path = File.expand_path("../source-fragments/fence_089.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)
  end
end
