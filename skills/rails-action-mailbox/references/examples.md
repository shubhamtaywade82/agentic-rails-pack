# Reference example

Reference for the `rails-action-mailbox` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Reference example

A mailbox that authenticates the sender before processing, creates its record, and hands attachments to Active Storage.

```ruby
class SupportMailbox < ApplicationMailbox
  routing /^support\+/i => :support

  before_processing :ensure_known_sender

  def process
    ticket = current_account.tickets.create!(
      subject: mail.subject,
      from_address: mail.from.first
    )

    mail.attachments.each do |attachment|
      ticket.attachments.attach(
        io: attachment.body.to_io,
        filename: attachment.filename,
        content_type: attachment.mime_type
      )
    end
  end

  private

  def ensure_known_sender
    bounce_with Mailer.unrecognized_sender(mail) unless mail.from.first&.end_with?("@example.com")
  end
end
```
