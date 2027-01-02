require 'rails/generators/active_record'

module ActivityNotification
  module Generators
    # Migration generator to add event key columns to notifications table
    # for idempotent notifications and progress updates.
    # @example Run migration generator
    #   rails generate activity_notification:add_event_key_to_notifications
    class AddEventKeyToNotificationsGenerator < ActiveRecord::Generators::Base
      source_root File.expand_path("../../../templates/migrations", __FILE__)

      argument :name, type: :string, default: 'AddEventKeyToNotifications',
        desc: "The migration name"

      # Create migration file in application directory
      def create_migration_file
        @migration_name = name
        migration_template 'add_event_key_to_notifications.rb',
                           "db/migrate/#{name.underscore}.rb"
      end
    end
  end
end
