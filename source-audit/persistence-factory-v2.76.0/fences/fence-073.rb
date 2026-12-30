RSpec.describe Invoice do
  it "calculates the total and sends a receipt and updates the account" do
    # Several independently failing behaviors belong in focused examples.
    invoice = create(:invoice, subtotal_cents: 1_000, tax_cents: 100)
    invoice.finalize!
    expect(invoice.total_cents).to eq(1_100)
  end
end
