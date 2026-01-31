class CreateWebhookEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :webhook_events do |t|
      t.string :external_id, null: false
      t.string :event_type, null: false
      t.jsonb :payload, null: false, default: {}
      t.string :status, null: false, default: "pending"
      t.datetime :occurred_at, null: false
      t.datetime :processed_at
      t.text :error_message

      t.timestamps
    end

    add_index :webhook_events, [:external_id, :event_type], unique: true
    add_index :webhook_events, :status
  end
end
