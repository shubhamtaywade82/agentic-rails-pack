RSpec::Matchers.define :be_accepted_by do |policy|
  match do |actual|
    policy.accepts?(actual)
  end

  failure_message do |actual|
    "expected #{actual.inspect} to be accepted by #{policy}"
  end
end
