RSpec.describe "cached product summary", type: :request do
  it "does not serve the previous summary after the product changes" do
    product = create(:product, summary: "Old summary")
    get product_path(product)
    expect(response.body).to include("Old summary")

    product.update!(summary: "Updated summary")
    get product_path(product)

    expect(response.body).to include("Updated summary")
    expect(response.body).not_to include("Old summary")
  end
end
