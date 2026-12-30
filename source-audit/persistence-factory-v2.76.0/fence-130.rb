RSpec.describe User, type: :model do
  it 'finds a record through the supported deterministic lookup' do
    user = described_class.create!(email: 'person@example.test')

    expect(described_class.find_by(email: 'person@example.test')).to eq(user)
  end

  it 'does not rely on ciphertext equality for non-deterministic data' do
    first = described_class.create!(private_note: 'same text')
    second = described_class.create!(private_note: 'same text')

    expect(first.reload.private_note).to eq('same text')
    expect(second.reload.private_note).to eq('same text')
  end
end
