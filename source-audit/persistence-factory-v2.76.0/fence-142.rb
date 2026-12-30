RSpec.describe "read-only database routing" do
  it "uses the reading role inside the block and restores the writer afterward" do
    expect do
      ApplicationRecord.connected_to(role: :reading, prevent_writes: true) do
        expect(ApplicationRecord.current_role).to eq(:reading)
        expect { Account.create!(name: "must-not-write") }
          .to raise_error(ActiveRecord::ReadOnlyError)
      end
    end.not_to raise_error

    expect(ApplicationRecord.current_role).to eq(:writing)
  end
end
