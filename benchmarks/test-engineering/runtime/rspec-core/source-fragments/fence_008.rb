expect(calculated_rate).to be_within(0.0001).of(expected_rate)
expect(score).to be_between(0, 100).inclusive
