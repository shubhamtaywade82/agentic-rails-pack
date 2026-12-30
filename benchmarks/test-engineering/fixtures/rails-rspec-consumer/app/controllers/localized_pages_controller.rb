class LocalizedPagesController < ApplicationController
  def index
    I18n.with_locale(params[:locale] || I18n.default_locale) do
      render plain: (I18n.locale == :fr ? "Bienvenue" : "ok")
    end
  end
end
