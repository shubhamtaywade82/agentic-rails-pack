RSpec.describe UpdateProduct, :real_commit do
  let!(:product) { create(:product) }

  after do
    if product
      begin
        product.delete
      ensure
        Rails.cache.delete([:product_summary, product.id])
      end
    end
  end

  it 'expires the product summary after the transaction commits' do
    Rails.cache.write([:product_summary, product.id], 'old')

    described_class.call(product:, attributes: { name: 'New name' })

    expect(Rails.cache.read([:product_summary, product.id])).to be_nil
  end

  it 'does not expose data from a rolled-back transaction' do
    key = [:product_summary, product.id]
    Rails.cache.write(key, 'Original')

    expect do
      Product.transaction do
        product.update!(name: 'Uncommitted')
        raise ActiveRecord::Rollback
      end
    end.not_to change { Rails.cache.read(key) }
  end
end
