module Billing
  # The code that was in Billing before the split, unchanged.
  module LocalBackend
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

    def self.mark_paid_by_hand(key)
      Tenancy.transaction { Refund.find_by!(account_id: Tenancy.account_id, key:).mark_paid_by_hand! }
    end

    def self.refund_for(key)
      Tenancy.transaction { Refund.find_by(account_id: Tenancy.account_id, key:)&.summary }
    end
  end
end
