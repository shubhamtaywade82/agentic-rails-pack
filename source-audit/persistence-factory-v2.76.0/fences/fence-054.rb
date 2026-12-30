RSpec.describe Invoice, type: :model do
  it 'does not persist the parent when a nested line is invalid' do
    invoice = build(:invoice, line_items_attributes: [{ description: '', quantity: 1 }])

    expect { invoice.save }.not_to change(Invoice, :count)
    expect(invoice).not_to be_persisted
  end
end
