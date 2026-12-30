require "rails_helper"
require "graphql"

RSpec.describe ApiSchema do
  it "does not expose another user's draft" do
    author = create(:user)
    other_user = create(:user)
    draft = create(:post, :draft, author:)
    global_id = described_class.id_from_object(draft, Types::Post, {})

    result = described_class.execute(
      "query($id: ID!) { node(id: $id) { ... on Post { title } } }",
      variables: { "id" => global_id },
      context: { current_user: other_user }
    )

    expect(result.dig("data", "node")).to be_nil
  end
end
