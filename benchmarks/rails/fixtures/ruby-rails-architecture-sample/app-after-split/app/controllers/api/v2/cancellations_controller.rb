module Api
  module V2
    class CancellationsController < BaseController
      def create
        booking = Bookings.cancel(params.expect(:booking_id))
        render json: { booking: { id: booking.id, status: booking.status },
                       refund: refund_json(booking) }
      end

      private

      def refund_json(booking)
        refund = booking.refund
        return unless refund

        { status: refund.status,
          amount: { cents: refund.amount_cents, currency: booking.currency } }
      end
    end
  end
end
