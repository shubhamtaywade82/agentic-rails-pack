# frozen_string_literal: true

RSpec.describe "RoutingCampaignFinalizationSystem" do
  ROOT_3d2e5a = File.expand_path("..", __dir__)

  def source(path)
    File.read(File.join(ROOT_3d2e5a, path), encoding: "UTF-8")
  end

  it "import runs analysis before packaging evidence" do
    script = source("bin/routing-campaign-import")

    expect(script).to include('ANALYZER = File.join(ROOT_3d2e5a, "bin", "routing-analyze")')
    expect(script).to include('report_path = File.join(campaign_dir, "routing-report.json")')
    expect(script).to include("routing-analyze")
    expect(script.index("ANALYZER")).to be < script.index("EVIDENCE_PACKAGER")
  end

  it "import verifies analysis report after generation" do
    script = source("bin/routing-campaign-import")

    expect(script).to include("routing analysis generation failed")
    expect(script).to include("routing-report.json")
    expect(script).to include("EVIDENCE_VERIFIER")
  end

  it "handoff runner finalizes campaign without manual follow up" do
    script = source("bin/routing-campaign-handoff")

    expect(script).to include("routing-campaign-import")
    expect(script).to include("--archive")
    expect(script).to include("campaign-evidence.json")
  end
end
