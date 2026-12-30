RSpec.describe User, type: :model do
  it 'requires identity verification when publishing' do
    user = build(:user, verified_at: nil)

    expect(user).not_to be_valid(:publish)
    expect(user.errors.attribute_names).to include(:verified_at)
  end
end
