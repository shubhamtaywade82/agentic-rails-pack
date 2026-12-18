# frozen_string_literal: true

class ArticleView
  def initialize(locale_templates:)
    @locale_templates = locale_templates
    @sanitizer = Rails::HTML5::SafeListSanitizer.new
    @context = ActionView::Base.with_empty_template_cache.new(ActionView::LookupContext.new([]), {}, nil)
  end

  def render_partial(article:, strict: true)
    raise ArgumentError, "article required" if strict && !article

    title = ERB::Util.html_escape(article.fetch(:title))
    summary = @sanitizer.sanitize(article.fetch(:summary).to_s, tags: %w[br])
    @context.content_tag(:article) do
      @context.content_tag(:h1, title.html_safe) + @context.content_tag(:p, summary.html_safe)
    end
  end

  def render_layout(body:, layout: :application)
    tag = layout == :application ? :main : :section
    @context.content_tag(tag, body.to_s.html_safe)
  end

  def localized_template(locale)
    @locale_templates.fetch(locale) { @locale_templates.fetch(:default) }
  end

  def helper_format(article)
    article.fetch(:title).strip
  end

  def render_collection(articles:)
    articles.map { |article| render_partial(article: article) }
  end
end
