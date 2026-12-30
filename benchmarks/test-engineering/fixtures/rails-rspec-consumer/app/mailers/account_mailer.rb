class AccountMailer < ApplicationMailer
  def invitation(email)
    mail(to: email, subject: "Invitation")
  end
end
