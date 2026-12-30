RSpec.describe ReceiptMailer, type: :mailer do
  it "uses the supplied tenant context" do
    tenant = create(:tenant, mail_from: "billing@example.test")
    user = create(:user, tenant: tenant)

    mail = described_class.with(tenant: tenant, user: user).receipt

    expect(mail.to).to eq([user.email])
    expect(mail.from).to eq([tenant.mail_from])
  end
end
