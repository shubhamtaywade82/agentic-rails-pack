require "rails_helper"
require "pg"

RSpec.describe "PostgreSQL", type: :request do
  it "connects and queries" do
    conn = PG.connect(dbname: "testdb", user: "nemesis")
    result = conn.exec("SELECT 1 AS one")
    expect(result.getvalue(0, 0)).to eq("1")
    conn.close
  end
end
