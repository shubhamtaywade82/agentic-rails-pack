# frozen_string_literal: true
require "rspec"

module MyGem
  class MemoryAdapter
    def initialize; @store = {}; end
    def write(key, value); @store[key] = value; end
    def read(key); @store[key]; end
    def close; @store.clear; end
  end
end

RSpec.describe MyGem::MemoryAdapter do
  it "writes and reads" do
    adapter = described_class.new
    adapter.write("k", "v")
    expect(adapter.read("k")).to eq("v")
    adapter.close
  end
end
