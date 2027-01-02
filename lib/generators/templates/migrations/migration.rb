# Migration responsible for creating a table with notifications
class <%= @migration_name %> < ActiveRecord::Migration<%= "[#{Rails.version.to_f}]" %>
  # Create tables
  def change
    <% if @migration_tables.include?('notifications') %>create_table :notifications do |t|
      t.belongs_to :target,     polymorphic: true, index: true, null: false
      t.belongs_to :notifiable, polymorphic: true, index: true, null: false
      t.string     :key,                                        null: false
      t.belongs_to :group,      polymorphic: true, index: true
      t.integer    :group_owner_id,                index: true
      t.belongs_to :notifier,   polymorphic: true, index: true
      t.text       :parameters
      t.datetime   :opened_at
      t.string     :event_key
      t.bigint     :event_version

      t.timestamps null: false
    end
    add_index :notifications, [:target_type, :target_id, :event_key], unique: true, name: 'index_notifications_on_target_and_event_key', length: { target_type: 191, event_key: 191 }<% else %># create_table :notifications do |t|
    #   t.belongs_to :target,     polymorphic: true, index: true, null: false
    #   t.belongs_to :notifiable, polymorphic: true, index: true, null: false
    #   t.string     :key,                                        null: false
    #   t.belongs_to :group,      polymorphic: true, index: true
    #   t.integer    :group_owner_id,                index: true
    #   t.belongs_to :notifier,   polymorphic: true, index: true
    #   t.text       :parameters
    #   t.datetime   :opened_at
    #   t.string     :event_key
    #   t.bigint     :event_version
    #
    #   t.timestamps null: false
    # end
    # add_index :notifications, [:target_type, :target_id, :event_key], unique: true, name: 'index_notifications_on_target_and_event_key', length: { target_type: 191, event_key: 191 }<% end %>

    <% if @migration_tables.include?('subscriptions') %>create_table :subscriptions do |t|
      t.belongs_to :target,     polymorphic: true, index: true, null: false
      t.belongs_to :notifiable, polymorphic: true, index: true
      t.string     :key,                           index: true, null: false
      t.boolean    :subscribing,                                null: false, default: true
      t.boolean    :subscribing_to_email,                       null: false, default: true
      t.datetime   :subscribed_at
      t.datetime   :unsubscribed_at
      t.datetime   :subscribed_to_email_at
      t.datetime   :unsubscribed_to_email_at
      t.text       :optional_targets

      t.timestamps null: false
    end
    add_index :subscriptions, [:target_type, :target_id, :key, :notifiable_type, :notifiable_id], unique: true, name: 'index_subscriptions_uniqueness', length: { target_type: 191, key: 191, notifiable_type: 191 }<% else %># create_table :subscriptions do |t|
    #   t.belongs_to :target,     polymorphic: true, index: true, null: false
    #   t.belongs_to :notifiable, polymorphic: true, index: true
    #   t.string     :key,                           index: true, null: false
    #   t.boolean    :subscribing,                                null: false, default: true
    #   t.boolean    :subscribing_to_email,                       null: false, default: true
    #   t.datetime   :subscribed_at
    #   t.datetime   :unsubscribed_at
    #   t.datetime   :subscribed_to_email_at
    #   t.datetime   :unsubscribed_to_email_at
    #   t.text       :optional_targets
    #
    #   t.timestamps null: false
    # end
    # add_index :subscriptions, [:target_type, :target_id, :key, :notifiable_type, :notifiable_id], unique: true, name: 'index_subscriptions_uniqueness', length: { target_type: 191, key: 191, notifiable_type: 191 }<% end %>
  end
end
