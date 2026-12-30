RSpec.describe AccountMailer, type: :mailer do
  it "routes an invitation to the intended recipient with a safe reply address" do
    inviter = create(:user, email: "owner@example.test")
    invitee = create(:invitation, email: "guest@example.test", inviter: inviter)

    mail = described_class.invitation(invitee)

    expect(mail.to).to eq(["guest@example.test"])
    expect(mail.from).to eq(["notifications@example.test"])
    expect(mail.reply_to).to eq([inviter.email])
  end
end
