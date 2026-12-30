RSpec.describe Article, type: :model do
  it 'does not render executable markup from untrusted rich text' do
    article = create(
      :article,
      content: '<p>hello</p><script>alert(1)</script><img src="x" onerror="alert(1)">' 
    )

    html = article.reload.content.to_s

    expect(html).to include('<p>hello</p>')
    expect(html).not_to match(/<script\b/i)
    expect(html).not_to match(/\sonerror\s*=/i)
    expect(html).not_to match(/javascript\s*:/i)
  end
end
