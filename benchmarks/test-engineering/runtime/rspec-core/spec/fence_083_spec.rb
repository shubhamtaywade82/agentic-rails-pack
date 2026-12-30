RSpec.describe "temporary process configuration" do
  around do |example|
    key = "FEATURE_SWITCH"
    existed = ENV.key?(key)
    previous = ENV[key]

    begin
      ENV[key] = "enabled"
      example.run
    ensure
      existed ? ENV[key] = previous : ENV.delete(key)
    end
  end

  it "runs with the feature enabled" do
    expect(ENV.fetch("FEATURE_SWITCH")).to eq("enabled")
  end
end
