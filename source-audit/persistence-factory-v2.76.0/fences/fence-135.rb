RSpec.describe UserExporter do
  it 'omits encrypted secrets from the public export' do
    user = create(:user, recovery_code: 'private-code')

    payload = described_class.new(user).as_json

    expect(payload).not_to have_key('recovery_code')
    expect(payload.to_json).not_to include('private-code')
  end
end
