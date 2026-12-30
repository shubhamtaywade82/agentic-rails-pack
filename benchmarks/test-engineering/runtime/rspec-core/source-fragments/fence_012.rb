require "timeout"

# Define the fallback first; the later argument-specific stub takes precedence.
allow(gateway).to receive(:fetch).and_raise(Timeout::Error)
allow(gateway).to receive(:fetch).with("item-42").and_return(item)
allow(iterator).to receive(:each).and_yield(first).and_yield(second)

expect(publisher).to receive(:publish).with(event).once
