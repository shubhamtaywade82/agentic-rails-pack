class ParseError < StandardError; end

RSpec.describe "exception matcher fragment from handbook fence 7" do
  it "matches the documented exception class and message" do
    parser = lambda do |input|
      raise ParseError, "unsupported format" if input == "invalid"
    end

    fragment_path = File.expand_path("../source-fragments/fence_007.rb", __dir__)
    eval(File.read(fragment_path, encoding: "UTF-8"), binding, fragment_path, 1)
  end
end
