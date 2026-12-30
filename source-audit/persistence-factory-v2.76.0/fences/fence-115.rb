RSpec.describe ReceiptMailer, type: :mailer do
  it "builds a message without contacting an SMTP server" do
    user = create(:user, email: "buyer@example.test")

    mail = described_class.receipt(user)

    expect(mail.to).to eq(["buyer@example.test"])
    expect(mail.subject).to eq("Your receipt")
    expect(ActionMailer::Base.delivery_method).to eq(:test)
  end
end
