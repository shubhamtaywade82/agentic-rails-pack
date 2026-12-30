RSpec.describe Article, type: :model do
  it 'persists formatted rich text and exposes the expected plain text' do
    article = create(:article, content: '<p>Release <strong>notes</strong></p>')

    reloaded = Article.find(article.id)

    expect(reloaded.content.to_s).to include('<strong>notes</strong>')
    expect(reloaded.content.to_plain_text).to include('Release notes')
  end
end
