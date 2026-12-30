RSpec.describe "change matcher fragment from handbook fence 6" do
  it "detects a balance change and a count change" do
    account = Struct.new(:balance).new(100)
    allow(account).to receive(:reload).and_return(account)

    service = -> { account.balance -= 25 }

    order_count = 0
    Order = Class.new do
      define_singleton_method(:count) { order_count }
      define_singleton_method(:create!) { |attributes| order_count += 1 }
    end
    attributes = { name: "order" }
    described_class = Order

    fragment_path = File.expand_path("../source-fragments/fence_006.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)

    expect(account.balance).to eq(75)
    expect(Order.count).to eq(1)
  end
end
