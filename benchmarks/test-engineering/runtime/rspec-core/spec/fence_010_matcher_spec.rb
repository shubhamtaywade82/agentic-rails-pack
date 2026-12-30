RSpec.describe "custom matcher from handbook fence 10" do
  let(:policy) { double("policy") }

  it "accepts values approved by the supplied policy" do
    allow(policy).to receive(:accepts?).with("safe-value").and_return(true)

    expect("safe-value").to be_accepted_by(policy)
  end

  it "reports the rejected value in its failure message" do
    allow(policy).to receive(:accepts?).with("unsafe-value").and_return(false)

    expect do
      expect("unsafe-value").to be_accepted_by(policy)
    end.to raise_error(
      RSpec::Expectations::ExpectationNotMetError,
      /expected "unsafe-value" to be accepted by/
    )
  end
end
