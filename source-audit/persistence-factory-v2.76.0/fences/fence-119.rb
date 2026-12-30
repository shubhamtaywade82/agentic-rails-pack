RSpec.describe StatementMailer, type: :mailer do
  it "attaches the statement with the documented media type" do
    account = create(:account)
    mail = described_class.monthly_statement(account, file_fixture("statement.pdf").read)

    attachment = mail.attachments.first
    expect(attachment.filename).to eq("statement.pdf")
    expect(attachment.mime_type).to eq("application/pdf")
    expect(attachment.body.decoded).not_to be_empty
  end
end
