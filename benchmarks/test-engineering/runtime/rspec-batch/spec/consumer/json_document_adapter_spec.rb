# frozen_string_literal: true
require "rspec"
require "json"

module DocumentAdapter
  class ParseError < StandardError; end
end

class JsonDocumentAdapter
  def parse(input)
    JSON.parse(input)
  rescue JSON::ParserError
    raise DocumentAdapter::ParseError, "invalid json"
  end
end

RSpec.describe JsonDocumentAdapter do
  it "parses valid JSON" do
    expect(described_class.new.parse('{"a":1}')).to eq("a" => 1)
  end
  it "raises on invalid JSON" do
    expect { described_class.new.parse("{bad") }.to raise_error(DocumentAdapter::ParseError)
  end
end
