# Everything the rest of the application may ask of billing.
module Billing
  class KeyReused < StandardError; end

  RefundStatus = Data.define(:key, :status, :amount_cents)

  def self.table_name_prefix = "billing_"

  # Records that money is owed. Call it inside the transaction that creates the debt:
  # both are saved or neither is. Nothing leaves the process until after the commit.
  def self.request_refund(key:, payment_id:, amount_cents:)
    Tenancy.transaction do
      refund = Refund.create_with(payment_id:, amount_cents:)
                     .create_or_find_by!(account_id: Tenancy.account_id, key:)

      unless refund.payment_id == payment_id && refund.amount_cents == amount_cents
        raise KeyReused, "#{key} already names a different refund"
      end

      ProcessRefundJob.perform_later(refund.id) if refund.previously_new_record?
      refund.summary
    end
  end

  # Closes a refund that someone paid outside the application.
  def self.mark_paid_by_hand(key)
    Tenancy.transaction { Refund.find_by!(account_id: Tenancy.account_id, key:).mark_paid_by_hand! }
  end

  def self.refund_for(key)
    Tenancy.transaction { Refund.find_by(account_id: Tenancy.account_id, key:)&.summary }
  end
end
