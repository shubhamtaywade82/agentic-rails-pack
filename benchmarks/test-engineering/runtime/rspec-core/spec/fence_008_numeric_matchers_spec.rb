RSpec.describe "numeric matcher fragment from handbook fence 8" do
  it "checks a domain tolerance and an inclusive range boundary" do
    calculated_rate = 0.12504
    expected_rate = 0.125
    score = 100

    fragment_path = File.expand_path("../source-fragments/fence_008.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)
  end
end
