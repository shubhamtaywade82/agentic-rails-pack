# This migration comes from webhooks (originally 20261230000004)
class CreateWebhooksEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :webhooks_events do |t|
      t.string   :provider,    null: false
      t.string   :external_id, null: false
      t.jsonb    :payload,     null: false
      t.datetime :processed_at
      t.timestamps

      t.index %i[provider external_id], unique: true
    end
  end
end
