require "rails_helper"

RSpec.describe "Handbook fence 112" do
  before(:all) do
    unless ActiveRecord::Base.connection.table_exists?(:articles)
      ActiveRecord::Schema.define do
        create_table :articles, force: true do |t|
          t.timestamps
        end
      end
    end
    unless ActiveRecord::Base.connection.table_exists?(:action_text_rich_texts)
      ActiveRecord::Schema.define do
        create_table :action_text_rich_texts, force: true do |t|
          t.string :name, null: false
          t.text :body
          t.references :record, null: false, polymorphic: true, index: false
          t.timestamps
        end
        add_index :action_text_rich_texts, [:record_type, :record_id, :name], unique: true, name: "index_action_text_rich_texts_uniqueness"
      end
    end

    class Article < ApplicationRecord
      has_rich_text :content
    end unless defined?(Article)
  end

  it "persists formatted rich text and exposes the expected plain text" do
    article = Article.create!(content: "<p>Release <strong>notes</strong></p>")

    reloaded = Article.find(article.id)

    expect(reloaded.content.to_s).to include("<strong>notes</strong>")
    expect(reloaded.content.to_plain_text).to include("Release notes")
  end
end
