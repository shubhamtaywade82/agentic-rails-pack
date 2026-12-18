# Action Mailer Delivery, Retries, Configuration, and Testing Reference

Load when designing Action Mailer retry/idempotency contracts, SMTP/API provider adapters, attachment limits, security/privacy redaction, or deterministic mailer tests.

## Delivery, commit timing, and idempotency

- Prefer `deliver_later` (Active Job) unless synchronous `deliver_now` is explicitly contracted; enqueue after commit (`after_commit`) when rendering depends on persisted records.
- Email is at-least-once delivery: track business-event ID vs delivery attempt ID separately, treat failed SMTP/API calls as uncertain outcomes, and avoid blindly retrying permanent rejections (invalid recipients, 4xx auth/validation errors).

## Provider boundary, attachments, and secrets

- Isolate SMTP/API credentials, TLS config, timeouts (`open_timeout`/`read_timeout`), and sandbox interceptors out of domain code; never log full bodies or SMTP credentials.
- Pass durable record IDs rather than large serialized attachments into jobs; respect attachment MIME/size constraints.

## Reference example

```ruby
class InvoiceMailer < ApplicationMailer
  def issued(invoice)
    @invoice = invoice
    attach_pdf(invoice)

    mail(
      to: invoice.customer_email,
      reply_to: "support@example.com",
      subject: t(".subject", ref: invoice.reference)
    )
  end

  private

  def attach_pdf(invoice)
    pdf = InvoicePdf.render(invoice) # rendering delegated to a tested PORO, not the mailer
    attachments["invoice-#{invoice.reference}.pdf"] = {
      mime_type: "application/pdf",
      content: pdf
    }
  end
end

# Always enqueue, never render synchronously in a request:
# InvoiceMailer.with(invoice: invoice).issued.deliver_later
```
