RSpec.describe 'encrypted data key rotation' do
  it 'continues reading legacy ciphertext during the transition' do
    record = LegacyEncryptedRecord.create!(secret: 'legacy-value')

    expect(record.reload.secret).to eq('legacy-value')
  end
end
