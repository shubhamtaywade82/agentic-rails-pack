RSpec.describe Subscription do
  it "keeps the requested plan when created" do
    account = create(:account)
    plan = create(:plan, code: "team-monthly")

    subscription = create(:subscription, account: account, plan: plan)

    expect(subscription.reload.plan).to eq(plan)
  end
end
