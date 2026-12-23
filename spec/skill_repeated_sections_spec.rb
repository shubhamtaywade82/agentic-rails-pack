# frozen_string_literal: true

# A merge can paste the same section into a skill more than once. Every copy is
# loaded into an agent's context, and the validators accept it.
RSpec.describe("SkillRepeatedSections") do
  # "## " sections, heading included. A "## " line inside a code fence belongs
  # to the example, not to the skill.
  def sections(text)
    fenced = false
    chunks = text.each_line.slice_before do |line|
      fenced = !fenced if line.start_with?("```")
      !fenced && line.start_with?("## ")
    end
    chunks.filter_map { |lines| lines.join.strip if lines.first.start_with?("## ") }
  end

  def repeated_headings(text)
    sections(text).tally.select { |_section, count| count > 1 }.keys.map { |section| section.lines.first.strip }
  end

  let(:skills) { Dir[File.join(ROOT_DIR, "skills", "*", "SKILL.md")] }

  it "reports a section that is pasted twice" do
    text = "# Skill\n\n## References\n\n- a\n\n## References\n\n- a\n"

    expect(repeated_headings(text)).to(eq(["## References"]))
  end

  it "allows one heading to introduce two different sections" do
    text = "## Verification\n\nRun the tests.\n\n## Verification\n\nRun the analyzers.\n"

    expect(repeated_headings(text)).to(be_empty)
  end

  it "ignores headings inside code fences" do
    text = "## Example\n\n```md\n## Note\n\n## Note\n\n```\n"

    expect(repeated_headings(text)).to(be_empty)
  end

  it "finds the skills to check" do
    expect(skills).to(include(File.join(ROOT_DIR, "skills", "rails-hotwire", "SKILL.md")))
  end

  it "finds no repeated section in any skill" do
    offenders = skills.select { |path| repeated_headings(File.read(path, encoding: "UTF-8")).any? }

    expect(offenders).to(be_empty)
  end
end
