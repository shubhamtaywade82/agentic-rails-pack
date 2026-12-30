class OrderMailer < ApplicationMailer
  def confirmation(order_id)
    mail(to: "user@example.com", subject: "Order confirmed")
  end
end
