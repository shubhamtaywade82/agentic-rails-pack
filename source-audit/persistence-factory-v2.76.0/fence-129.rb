RSpec.describe Customer, type: :model do
  it 'round-trips an encrypted tax identifier' do
    customer = described_class.create!(tax_identifier: 'TEST-1234')

    expect(customer.reload.tax_identifier).to eq('TEST-1234')
  end

  it 'does not expose the plaintext in the stored attribute' do
    customer = described_class.create!(tax_identifier: 'TEST-1234')

    expect(customer.reload.read_attribute_before_type_cast(:tax_identifier)).not_to eq('TEST-1234')
  end
end
