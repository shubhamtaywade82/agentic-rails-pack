module Billing
  # Run on a schedule. Picks up refunds whose job was lost in a crash, ran out of
  # retries, or waited while automatic refunds were switched off.
  class SweepRefundsJob < ApplicationJob
    OLDER_THAN = 15.minutes

    def perform
      Tenancy.each_account do
        next unless Tenancy.settings.automatic_refunds

        Tenancy.transaction do
          Refund.unfinished.where(updated_at: ...OLDER_THAN.ago).find_each do |refund|
            Rails.logger.warn("event=refund_stale refund_id=#{refund.id} status=#{refund.status}")
            ProcessRefundJob.perform_later(refund.id)
          end
        end
      end
    end
  end
end
