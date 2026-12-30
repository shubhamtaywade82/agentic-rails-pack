RSpec.describe Trial do
  include ActiveSupport::Testing::TimeHelpers

  it "expires at the configured instant" do
    start = Time.zone.parse("2026-01-01 09:00:00")
    travel_to(start) do
      trial = described_class.create!(started_at: Time.current, duration: 7.days)

      travel 7.days do
        expect(trial.reload).to be_expired
      end
    end
  end
end
