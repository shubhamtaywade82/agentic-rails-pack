RSpec.describe ReceiptMailer, type: :mailer do
  it "renders equivalent text and HTML receipt information" do
    order = create(:order, number: "R-1042", total_cents: 12500)
    mail = described_class.receipt(order)

    expect(mail).to be_multipart
    expect(mail.text_part.body.decoded).to include("R-1042", "$125.00")
    expect(mail.html_part.body.decoded).to include("R-1042", "$125.00")
  end
end
