# frozen_string_literal: true

class ArticleContent
  def initialize(article:, authorized_attachment_ids:)
    @article = article
    @authorized_attachment_ids = authorized_attachment_ids
    @sanitizer = Rails::HTML5::SafeListSanitizer.new
  end

  def update(raw_html:)
    cleaned = sanitize(raw_html)
    @article[:content] = ActionText::Content.new(cleaned).to_html
  end

  def render
    @article.fetch(:content)
  end

  def api_representation
    { id: @article.fetch(:id), content: render }
  end

  def authorize_attachable(id)
    @authorized_attachment_ids.include?(id)
  end

  private

  def sanitize(html)
    @sanitizer.sanitize(html.to_s)
  end
end
