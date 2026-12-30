RSpec.describe Discount do
  describe ".apply" do
    before do
      fragment_path = File.expand_path("../source-fragments/fence_172.rb", __dir__)
      eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)
    end

    it "applies the percentage and rounds to whole cents" do
      expect(described_class.apply(1_999, 15)).to eq(1_699)
    end

    it "accepts the zero and full-discount boundaries" do
      expect(described_class.apply(500, 0)).to eq(500)
      expect(described_class.apply(500, 100)).to eq(0)
    end

    it "rejects values outside the domain" do
      expect { described_class.apply(-1, 10) }.to raise_error(ArgumentError)
      expect { described_class.apply(100, 101) }.to raise_error(ArgumentError)
    end
  end
end
