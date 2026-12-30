RSpec.describe ApiSchema do
  it 'does not expose another user’s private record' do
    result = described_class.execute(
      '{ account { privateNotes } }',
      context: { current_user: create(:user) }
    )

    expect(result.dig('data', 'account', 'privateNotes')).to be_nil
  end
end
