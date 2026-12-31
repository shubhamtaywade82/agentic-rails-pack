module Billing
  # Records the request in our own database, inside the caller's transaction, and
  # delivers it to the billing service after the commit. Reads never leave the process.
  module RemoteBackend
    def self.request_refund(key:, payment_id:, amount_cents:)
      Tenancy.transaction do
        request = RemoteRefund.create_with(payment_id:, amount_cents:)
                              .create_or_find_by!(account_id: Tenancy.account_id, key:)

        unless request.payment_id == payment_id && request.amount_cents == amount_cents
          raise KeyReused, "#{key} already names a different refund"
        end

        DeliverRefundJob.perform_later(request.id) if request.previously_new_record?
        request.summary
      end
    end

    # A final status is written once. A late or repeated message changes nothing.
    def self.record_result(key:, status:)
      raise ArgumentError, "not a final status: #{status}" unless %w[succeeded failed].include?(status)

      Tenancy.transaction do
        RemoteRefund.where(account_id: Tenancy.account_id, key:, status: "requested")
                    .update_all(status:, delivered_at: Time.current, updated_at: Time.current)
      end
    end

    # Only the service knows whether it has sent a refund, so close it there.
    def self.mark_paid_by_hand(key)
      raise ClosedElsewhere, "#{key} belongs to the billing service"
    end

    def self.refund_for(key)
      Tenancy.transaction { RemoteRefund.find_by(account_id: Tenancy.account_id, key:)&.summary }
    end
  end
end
