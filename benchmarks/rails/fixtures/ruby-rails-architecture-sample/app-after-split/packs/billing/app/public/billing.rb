# The same methods as before. Callers cannot tell which side does the work.
module Billing
  class KeyReused < StandardError; end
  class ClosedElsewhere < StandardError; end

  RefundStatus = Data.define(:key, :status, :amount_cents)

  def self.table_name_prefix = "billing_"

  # A key stays where it was first recorded, so switching an account over
  # (or back) can never create the same refund twice.
  def self.request_refund(key:, payment_id:, amount_cents:)
    owner = backends.find { |backend| backend.refund_for(key) } || current_backend
    owner.request_refund(key:, payment_id:, amount_cents:)
  end

  def self.mark_paid_by_hand(key)
    owner = backends.find { |backend| backend.refund_for(key) } || LocalBackend
    owner.mark_paid_by_hand(key)
  end

  def self.refund_for(key)
    backends.lazy.filter_map { |backend| backend.refund_for(key) }.first
  end

  # The service reports the final result here, through a signed webhook.
  def self.record_result(key:, status:)
    RemoteBackend.record_result(key:, status:)
  end

  def self.backends = [ LocalBackend, RemoteBackend ]

  def self.current_backend
    Tenancy.settings.billing_service ? RemoteBackend : LocalBackend
  end
  private_class_method :backends, :current_backend
end
