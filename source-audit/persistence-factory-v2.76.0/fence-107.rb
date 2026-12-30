require "stringio"

RSpec.describe User, type: :model do
  it 'stores the uploaded bytes with the saved attachment' do
    user = build(:user)
    user.avatar.attach(
      io: StringIO.new('small fixture payload'),
      filename: 'avatar.txt',
      content_type: 'text/plain'
    )

    user.save!

    expect(user.reload.avatar).to be_attached
    expect(user.avatar.blob.download).to eq('small fixture payload')
  end
end
