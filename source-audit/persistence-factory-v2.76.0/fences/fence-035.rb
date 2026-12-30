RSpec.describe AccountMailer, type: :mailer do
  it "renders the account invitation" do
    user = create(:user)
    mail = described_class.invitation(user)

    expect(mail.to).to eq([user.email])
    expect(mail.subject).to eq("Your account invitation")
    expect(mail.body.encoded).to include(user.name)
  end
end
