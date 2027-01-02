ActivityNotification.configure do |config|

  # Configure ORM name for ActivityNotification.
  # Set :active_record, :mongoid or :dynamoid.
  ENV['AN_ORM'] = 'active_record' if ['mongoid', 'dynamoid'].exclude?(ENV['AN_ORM'])
  config.orm = ENV['AN_ORM'].to_sym

  # Configure table name to store notification data.
  config.notification_table_name = "notifications"

  # Configure table name to store subscription data.
  config.subscription_table_name = "subscriptions"

  # Configure if email notification is enabled as default.
  # Note that you can configure them for each model by acts_as roles.
  # Set true when you want to turn on email notifications as default.
  config.email_enabled = false

  # Configure if subscription is managed.
  # Note that this parameter must be true when you want use subscription management.
  # However, you can also configure them for each model by acts_as roles.
  # Set true when you want to turn on subscription management as default.
  config.subscription_enabled = false

  # Configure default subscription value to use when the subscription record does not configured.
  # Note that you can configure them for each method calling as default argument.
  # Set false when you want to unsubscribe to any notifications as default.
  config.subscribe_as_default = true

  # Configure default email subscription value to use when the subscription record does not configured.
  # Note that you can configure them for each method calling as default argument.
  # Set false when you want to unsubscribe to email notifications as default.
  # config.subscribe_to_email_as_default = true

  # Configure default optional target subscription value to use when the subscription record does not configured.
  # Note that you can configure them for each method calling as default argument.
  # Set false when you want to unsubscribe to optional target notifications as default.
  # config.subscribe_to_optional_targets_as_default = true

  # Configure the e-mail address which will be shown in ActivityNotification::Mailer,
  # note that it will be overwritten if you use your own mailer class with default "from" parameter.
  config.mailer_sender = 'please-change-me-at-config-initializers-activity_notification@example.com'

  # Configure the carbon copy (CC) email address(es) for notification emails.
  # You can set a single email address, an array of email addresses, or a Proc that returns either.
  # Note that this can be overridden per target by defining a mailer_cc method in the target model,
  # or per notification by defining overriding_notification_email_cc in the notifiable model.
  # config.mailer_cc = 'admin@example.com'
  # config.mailer_cc = ['admin@example.com', 'support@example.com']
  # config.mailer_cc = ->(key){ key.include?('urgent') ? 'urgent@example.com' : nil }

  # Configure default attachment(s) for notification emails.
  # Attachments are specified as Hash with :filename and :content (binary) or :path (file path).
  # Optional :mime_type is inferred from filename if not provided.
  # Can be overridden per target by defining a mailer_attachments method in the target model,
  # or per notification by defining overriding_notification_email_attachments in the notifiable model.
  # config.mailer_attachments = { filename: 'terms.pdf', path: Rails.root.join('public', 'terms.pdf') }
  # config.mailer_attachments = [
  #   { filename: 'logo.png', path: Rails.root.join('app/assets/images/logo.png') },
  #   { filename: 'terms.pdf', content: File.read(Rails.root.join('public', 'terms.pdf')) }
  # ]
  # config.mailer_attachments = ->(key) { key.include?('invoice') ? { filename: 'invoice.pdf', content: generate_pdf } : nil }

  # Configure the class responsible to send e-mails.
  # config.mailer = "ActivityNotification::Mailer"

  # Configure the parent class responsible to send e-mails.
  # config.parent_mailer = 'ActionMailer::Base'

  # Configure the parent job class for delayed notifications.
  # config.parent_job = 'ActiveJob::Base'

  # Configure the parent class for activity_notification controllers.
  # config.parent_controller = 'ApplicationController'

  # Configure the parent class for activity_notification channels.
  # config.parent_channel = 'ActionCable::Channel::Base'

  # Configure the custom mailer templates directory
  # config.mailer_templates_dir = 'activity_notification/mailer'

  # Configure default limit number of opened notifications you can get from opened* scope
  config.opened_index_limit = 10

  # Configure ActiveJob queue name for delayed notifications.
  config.active_job_queue = :activity_notification

  # Configure delimiter of composite key for DynamoDB.
  # Use a delimiter that does not occur in class names, such as '#' (default).
  # config.composite_key_delimiter = '#'

  # Configure if activity_notification stores notification records including associated records like target and notifiable..
  # This store_with_associated_records option can be set true only when you use mongoid or dynamoid ORM.
  config.store_with_associated_records = false

  # Configure if WebSocket subscription using ActionCable is enabled.
  # Note that you can configure them for each model by acts_as roles.
  # Set true when you want to turn on WebSocket subscription using ActionCable as default.
  config.action_cable_enabled = false

  # Configure if WebSocket API subscription using ActionCable is enabled.
  # Note that you can configure them for each model by acts_as roles.
  # Set true when you want to turn on WebSocket API subscription using ActionCable as default.
  config.action_cable_api_enabled = false

  # Configure if activity_notification publishes WebSocket notifications using ActionCable only to authenticated target with Devise.
  # Note that you can configure them for each model by acts_as roles.
  # Set true when you want to use Device integration with WebSocket subscription using ActionCable as default.
  # Without Devise integration, NotificationChannel and NotificationApiChannel authorize subscribers with config.authorize_target_subscription.
  config.action_cable_with_devise = false

  # Configure how the controllers without Devise integration authorize requests to targets.
  # The proc is called with the controller and the target, and the request is rejected with HTTP 403 unless it returns true.
  # The controllers reject every request when it is not configured. Use the :with_devise routing option instead to authenticate targets with Devise.
  # For example, with the authentication generator of Rails (bin/rails generate authentication):
  # config.authorize_target_request = ->(controller, target) { Current.user.present? && Current.user == target }

  # Configure how the controllers without Devise integration find the signed-in target for requests without target_id parameters,
  # such as with the :default_routes routing option. The proc is called with the controller and the target class, and returns the signed-in target or nil.
  # The requests are still authorized with config.authorize_target_request.
  # config.current_target_for_request = ->(controller, target_class) { Current.user }

  # Configure how the Action Cable channels without Devise integration authorize subscriptions to targets.
  # The proc is called with the channel and the target, and the subscription is rejected unless it returns true.
  # The channels reject every subscription when it is not configured. Use action_cable_with_devise option instead to authenticate targets with Devise.
  # For example, with ApplicationCable::Connection identified by current_user, as the authentication generator of Rails creates:
  # config.authorize_target_subscription = ->(channel, target) { channel.connection.current_user == target }

  # Configure how the Action Cable channels without Devise integration find the signed-in target for subscriptions without target_id parameters.
  # The proc is called with the channel and the target class, and returns the signed-in target or nil.
  # The subscriptions are still authorized with config.authorize_target_subscription.
  # config.current_target_for_subscription = ->(channel, target_class) { channel.connection.current_user }

  # Configure interval in seconds to authenticate subscribers of the ActionCable channels with Devise integration again.
  # The channels stop streaming to subscribers whose session or token is no longer valid. Set nil to authenticate them only when they subscribe.
  # Note that NotificationApiWithDeviseChannel stops streaming when the token is changed, e.g. with change_headers_on_each_request option of Devise Token Auth.
  # Default value is 300.
  # config.action_cable_reauthentication_interval = 300

  # Configure notification channel prefix for ActionCable.
  config.notification_channel_prefix = 'activity_notification_channel'

  # Configure notification API channel prefix for ActionCable.
  config.notification_api_channel_prefix = 'activity_notification_api_channel'

  # Configure if activity_notification internally rescues optional target errors. Default value is true.
  # See https://github.com/simukappu/activity_notification/issues/155 for more details.
  config.rescue_optional_target_errors = true

  # Configure if the REST API and the Action Cable API channel restrict embedded associated records in JSON responses.
  # When set true, associated records (target, notifiable, notifier, group, group members
  # and subscription target) are serialized with only their id and printable_* method values
  # instead of all database columns, to avoid exposing columns the frontend does not need.
  # Stored copies of associated records with store_with_associated_records are removed too.
  # Note that authentication and authorization of the REST API is still the responsibility of
  # your application (see the :with_devise routing option). Default value is true.
  # config.restrict_api_response_fields = true

  # Configure maximum number of group members embedded in each notification of the REST API and the Action Cable API channel.
  # The latest group members are embedded up to this value. Set nil to embed all group members.
  # Default value is 10.
  # config.api_group_members_limit = 10

  # Configure maximum number of records that notification and subscription index actions of the controllers return.
  # The limit request parameter is capped by this value, and this value is used when the limit parameter is not specified.
  # Set nil to remove the cap. Default value is 1000.
  # config.max_index_limit = 1000

end
