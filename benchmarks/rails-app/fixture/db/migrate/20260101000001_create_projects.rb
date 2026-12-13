class CreateProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.string :name, null: false
      t.string :status, null: false, default: "active"
      t.timestamps
    end
  end
end
