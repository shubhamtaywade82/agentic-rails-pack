RSpec.describe InvoiceSummary do
  it "keeps the query count bounded for a fixed collection" do
    account = create(:account)
    create_list(:invoice, 10, account: account)

    queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      next if payload[:name] == "SCHEMA" || payload[:cached]
      queries << payload[:sql]
    end

    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
      described_class.call(account: account)
    end

    expect(queries.length).to be <= 4
  end
end
