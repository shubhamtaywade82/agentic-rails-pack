# frozen_string_literal: true

class SecurityDeliveryMailer < ActionMailer::Base
  def notice(recipient:, subject:, body:)
    mail(to: recipient, subject: subject) do |format|
      format.text { render plain: body }
    end
  end
end

class SecurityMailer
  def initialize(users:)
    @users = users
  end

  def security_notice(user_id:, tenant_id:)
    u = @users.fetch(user_id)
    return nil unless u[:tenant_id] == tenant_id

    { to: u[:email], subject: "Security notification", body: "A security-sensitive change occurred." }
  end

  def deliver_later(user_id:, tenant_id:)
    message = security_notice(user_id: user_id, tenant_id: tenant_id)
    return nil unless message

    SecurityDeliveryMailer.notice(
      recipient: message[:to],
      subject: message[:subject],
      body: message[:body]
    ).deliver_later
    { job: "ActionMailer::MailDeliveryJob", arguments: message }
  end
end
