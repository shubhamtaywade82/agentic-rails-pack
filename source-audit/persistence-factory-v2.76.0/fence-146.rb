RSpec.describe Export::InvoiceBuilder do
  it "keeps allocations within the established budget" do
    records = create_list(:invoice, 100)
    GC.start
    before = GC.stat(:total_allocated_objects)

    described_class.new(records).call

    allocated = GC.stat(:total_allocated_objects) - before
    expect(allocated).to be < 25_000
  end
end
