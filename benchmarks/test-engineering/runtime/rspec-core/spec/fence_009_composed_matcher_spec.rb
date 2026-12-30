RSpec.describe "composed matcher fragment from handbook fence 9" do
  it "matches selected fields and a tolerance-aware numeric value" do
    payload = { "status" => "accepted", "amount" => 12.505 }

    fragment_path = File.expand_path("../source-fragments/fence_009.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)
  end
end
