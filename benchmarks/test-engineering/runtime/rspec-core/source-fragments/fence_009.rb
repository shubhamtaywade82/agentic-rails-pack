expect(payload).to include(
  "status" => "accepted",
  "amount" => a_value_within(0.01).of(12.50)
)
