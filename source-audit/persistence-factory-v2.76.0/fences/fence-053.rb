RSpec.describe Article, type: :model do
  it 'records the persisted title transition' do
    article = create(:article, title: 'Draft')
    article.update!(title: 'Published')

    expect(article.saved_change_to_title).to eq(['Draft', 'Published'])
  end
end
