RSpec.describe "RSpec Mocks fragment from handbook fence 12" do
  it "applies fallback and argument-specific stubs, yields values, and constrains an interaction" do
    gateway = double("gateway")
    iterator = double("iterator")
    publisher = double("publisher")
    item = Object.new
    first = :first
    second = :second
    event = Object.new

    fragment_path = File.expand_path("../source-fragments/fence_012.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)

    expect(gateway.fetch("item-42")).to equal(item)
    expect { gateway.fetch("different-item") }.to raise_error(Timeout::Error)

    yielded = []
    iterator.each { |value| yielded << value }
    expect(yielded).to eq([first, second])

    publisher.publish(event)
  end
end
