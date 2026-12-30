# frozen_string_literal: true
require "rspec"

module MyGem
  class ParseError < StandardError; end
  class Parser
    def self.parse(input)
      raise ParseError, "empty field" if input.split(",").any?(&:empty?)
      input.split(",")
    end
  end
end

RSpec.describe MyGem::Parser do
  it "parses alpha,beta" do
    expect(described_class.parse("alpha,beta")).to eq(%w[alpha beta])
  end
  it "reports malformed empty fields" do
    expect { described_class.parse("alpha,,beta") }.to raise_error(MyGem::ParseError, /empty/)
  end
end
