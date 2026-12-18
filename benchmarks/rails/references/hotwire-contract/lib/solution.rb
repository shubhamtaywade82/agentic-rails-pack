# frozen_string_literal: true

class HotwireFramesController < ActionController::Base
  def show
    authorized = request.headers["X-User-Authorized-Ids"].to_s.split(",").map(&:to_i)
    contract = HotwireContract.new(user: { tenant_id: 10 }, authorized_ids: authorized)
    result = contract.frame_response(id: params[:id].to_i, content: "ok")
    response.headers["Vary"] = "Turbo-Frame" if request.headers["Turbo-Frame"].present?
    if result[:status] == 200
      render html: "<turbo-frame id=\"#{result[:frame_id]}\">#{ERB::Util.html_escape(result[:body])}</turbo-frame>".html_safe
    else
      head :forbidden
    end
  end

  def stream
    head :forbidden
  end
end

class HotwireContract
  def initialize(user:, authorized_ids:)
    @user = user
    @authorized_ids = authorized_ids
  end

  # Frame and stream ids are DOM identifiers, not authorization; both
  # responses re-check access server-side.
  def frame_response(id:, content:)
    return { status: 403 } unless authorized?(id)

    { status: 200, frame_id: dom_id(id), body: content }
  end

  def stream_response(id:, action:, content:)
    return { status: 403 } unless authorized?(id)

    { status: 200, action: action, target: dom_id(id), body: content }
  end

  def csrf_valid?(token, expected)
    !token.nil? && !expected.nil? && ActiveSupport::SecurityUtils.secure_compare(token.to_s, expected.to_s)
  end

  # Private rendered HTML is cached per tenant.
  def cache_key(id:)
    "tenant:#{@user.fetch(:tenant_id)}:item:#{id}"
  end

  def controller_connect
    :connected
  end

  # Stimulus disconnect must release everything connect acquired.
  def controller_disconnect
    :disconnected
  end

  private

  def authorized?(id)
    @authorized_ids.include?(id)
  end

  def dom_id(id)
    "item_#{id}"
  end
end
