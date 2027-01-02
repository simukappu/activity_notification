# Migration to add event key columns to notifications table
# for idempotent notifications and progress updates.
class <%= @migration_name %> < ActiveRecord::Migration<%= "[#{Rails.version.to_f}]" %>
  def change
    add_column :notifications, :event_key,     :string
    add_column :notifications, :event_version, :bigint
    add_index :notifications, [:target_type, :target_id, :event_key], unique: true, name: 'index_notifications_on_target_and_event_key', length: { target_type: 191, event_key: 191 }
  end
end
