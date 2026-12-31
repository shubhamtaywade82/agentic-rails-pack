module Api
  module V1
    class CancellationsController < BaseController
      include DeprecatedEndpoint

      deprecated since: Time.utc(2027, 1, 15), sunset: Time.utc(2027, 7, 15),
                 guide: "https://api.example.com/docs/v2-migration"

      def create
        booking = Bookings.cancel(params.expect(:booking_id))
        render json: { id: booking.id, status: booking.status }
      end
    end
  end
end
