# Tells clients, in headers, that an endpoint is going away, and counts who still calls it.
module DeprecatedEndpoint
  extend ActiveSupport::Concern

  class_methods do
    def deprecated(since:, sunset:, guide:)
      raise ArgumentError, "sunset is before the deprecation date" if sunset < since

      # A before_action, so the headers are also sent when the action ends in an error.
      before_action do
        response.set_header("Deprecation", "@#{since.to_i}")                      # RFC 9745
        response.set_header("Sunset", sunset.httpdate)                            # RFC 8594
        response.set_header("Link", %(<#{guide}>; rel="deprecation"; type="text/html"))
        Rails.logger.info("event=deprecated_call endpoint=#{controller_path} account_id=#{@account_id}")
      end
    end
  end
end
