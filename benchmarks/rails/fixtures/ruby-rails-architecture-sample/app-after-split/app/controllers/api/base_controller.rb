module Api
  class BaseController < ApplicationController
    include ActionController::HttpAuthentication::Token::ControllerMethods

    before_action :authenticate
    around_action :for_account

    rescue_from Bookings::NotFound do
      render_error :not_found, "not_found"
    end

    rescue_from Bookings::TooLate do
      render_error :unprocessable_content, "too_late"
    end

    private

    def authenticate
      @account_id = authenticate_with_http_token { |token, _options| Tenancy.authenticate(token) }
      head :unauthorized unless @account_id
    end

    def for_account(&)
      Tenancy.with_account(@account_id, &)
    end

    def render_error(status, code)
      render json: { error: { code: } }, status:
    end
  end
end
