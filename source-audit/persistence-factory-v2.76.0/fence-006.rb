expect { service.call }
  .to change { account.reload.balance }.by(-25)

expect { described_class.create!(attributes) }
  .to change(Order, :count).by(1)
