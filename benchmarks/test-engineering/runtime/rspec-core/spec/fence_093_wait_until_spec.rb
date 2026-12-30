require "timeout"

RSpec.describe "wait_until helper from handbook fence 93" do
  it "returns a truthy condition and validates its arguments" do
    fragment_path = File.expand_path("../source-fragments/fence_093.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)

    expect(wait_until(timeout: 0.01) { true }).to be true
    expect { wait_until(timeout: 0) { false } }.to raise_error(Timeout::Error)
    expect { wait_until(timeout: -1, interval: 0.01) { true } }.to raise_error(ArgumentError)
    expect { wait_until(timeout: 0.01, interval: 0) { true } }.to raise_error(ArgumentError)
  end
end
