# frozen_string_literal: true
require "rspec"

module Api
  class Authentication
    Result = Struct.new(:unauthenticated?, :error_code, :error_message, keyword_init: true)
    def self.call(authorization:)
      if authorization.nil? || !authorization.start_with?("Bearer ")
        Result.new(unauthenticated?: true, error_code: :missing_credentials, error_message: "Missing or malformed bearer token")
      else
        Result.new(unauthenticated?: false, error_code: nil, error_message: nil)
      end
    end
  end
end

RSpec.describe Api::Authentication do
  it "unauthenticated when missing" do
    result = described_class.call(authorization: nil)
    expect(result.unauthenticated?).to be true
    expect(result.error_code).to eq(:missing_credentials)
  end
  it "unauthenticated when malformed" do
    result = described_class.call(authorization: "Basic x")
    expect(result.unauthenticated?).to be true
  end
end
