require "rails_helper"
require "tmpdir"
require Rails.root.join("script/boundary_ratchet").to_s
require Rails.root.join("script/unreferenced").to_s

RSpec.describe "Adoption scripts" do
  around { |example| Dir.mktmpdir { |root| @root = root and example.run } }

  def write(path, content)
    full = File.join(@root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
  end

  def todo(*files)
    write("packs/a/package_todo.yml",
          { "packs/b" => { "::B::Thing" => { "violations" => [ "privacy" ], "files" => files } } }.to_yaml)
  end

  describe BoundaryRatchet do
    subject(:ratchet) { described_class.new(@root) }

    before do
      FileUtils.mkdir_p(File.join(@root, "config"))
      todo("x.rb")
      ratchet.update!
    end

    it "accepts the same number or fewer" do
      expect(ratchet.increases).to be_empty
    end

    it "reports a package that got worse, and will not raise the baseline" do
      todo("x.rb", "y.rb")

      expect(ratchet.increases).to eq([ "packs/a: 1 -> 2" ])
      expect(ratchet.update!).to eq([ "packs/a: 1 -> 2" ])
      expect(ratchet.baseline).to eq("packs/a" => 1)
    end

    it "counts a package that appears for the first time" do
      write("packs/c/package_todo.yml", File.read(File.join(@root, "packs/a/package_todo.yml")))

      expect(ratchet.increases).to eq([ "packs/c: 0 -> 1" ])
    end
  end

  describe Unreferenced do
    it "lists only classes that nothing else mentions" do
      write("app/services/exit_order.rb", "class ExitOrder; end")
      write("app/services/old_exit_order.rb", "class OldExitOrder; end")
      write("app/services/nightly_report.rb", "class NightlyReport; end")
      write("app/jobs/close_job.rb", "ExitOrder.new")
      write("config/recurring.yml", "report:\n  class: NightlyReport\n")

      expect(described_class.new(@root, "app/services").call).to eq([ "app/services/old_exit_order.rb" ])
    end
  end
end
