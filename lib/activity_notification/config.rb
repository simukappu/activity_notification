module ActivityNotification
  # Class used to initialize configuration object.
  class Config

    # @overload :orm
    #   Returns ORM name for ActivityNotification (:active_record, :mongoid or :dynamodb)
    #   @return [Boolean] ORM name for ActivityNotification (:active_record, :mongoid or :dynamodb).
    attr_reader :orm

    # @overload enabled
    #   Returns whether ActivityNotification is enabled.
    #   This option is deprecated and has no effect.
    #   @return [Boolean] Whether ActivityNotification is enabled.
    attr_reader :enabled

    # @overload notification_table_name
    #   Returns table name to store notifications
    #   @return [String] Table name to store notifications.
    # @overload notification_table_name=(value)
    #   Sets table name to store notifications
    #   @param [String] notification_table_name The new notification_table_name
    #   @return [String] Table name to store notifications.
    attr_accessor :notification_table_name

    # @overload subscription_table_name
    #   Returns table name to store subscriptions
    #   @return [String] Table name to store subscriptions.
    # @overload subscription_table_name=(value)
    #   Sets table name to store subscriptions
    #   @param [String] notification_table_name The new subscription_table_name
    #   @return [String] Table name to store subscriptions.
    attr_accessor :subscription_table_name

    # @overload email_enabled
    #   Returns whether activity_notification sends notification email
    #   @return [Boolean] Whether activity_notification sends notification email.
    # @overload email_enabled=(value)
    #   Sets whether activity_notification sends notification email
    #   @param [Boolean] email_enabled The new email_enabled
    #   @return [Boolean] Whether activity_notification sends notification email.
    attr_accessor :email_enabled

    # @overload subscription_enabled
    #   Returns whether activity_notification manages subscriptions
    #   @return [Boolean] Whether activity_notification manages subscriptions.
    # @overload subscription_enabled=(value)
    #   Sets whether activity_notification manages subscriptions
    #   @param [Boolean] subscription_enabled The new subscription_enabled
    #   @return [Boolean] Whether activity_notification manages subscriptions.
    attr_accessor :subscription_enabled

    # @overload subscribe_as_default
    #   Returns default subscription value to use when the subscription record does not configured
    #   @return [Boolean] Default subscription value to use when the subscription record does not configured.
    # @overload default_subscription=(value)
    #   Sets default subscription value to use when the subscription record does not configured
    #   @param [Boolean] subscribe_as_default The new subscribe_as_default
    #   @return [Boolean] Default subscription value to use when the subscription record does not configured.
    attr_accessor :subscribe_as_default

    # @overload subscribe_to_email_as_default=(value)
    #   Sets default email subscription value to use when the subscription record does not configured
    #   @param [Boolean] subscribe_to_email_as_default The new subscribe_to_email_as_default
    #   @return [Boolean] Default email subscription value to use when the subscription record does not configured.
    attr_writer :subscribe_to_email_as_default

    # @overload subscribe_to_optional_targets_as_default=(value)
    #   Sets default optional target subscription value to use when the subscription record does not configured
    #   @param [Boolean] subscribe_to_optional_targets_as_default The new subscribe_to_optional_targets_as_default
    #   @return [Boolean] Default optional target subscription value to use when the subscription record does not configured.
    attr_writer :subscribe_to_optional_targets_as_default

    # @overload mailer_sender
    #   Returns email address as sender of notification email
    #   @return [String] Email address as sender of notification email.
    # @overload mailer_sender=(value)
    #   Sets email address as sender of notification email
    #   @param [String] mailer_sender The new mailer_sender
    #   @return [String] Email address as sender of notification email.
    attr_accessor :mailer_sender

    # @overload mailer_cc
    #   Returns carbon copy (CC) email address(es) for notification email
    #   @return [String, Array<String>, Proc] CC email address(es) for notification email.
    # @overload mailer_cc=(value)
    #   Sets carbon copy (CC) email address(es) for notification email
    #   @param [String, Array<String>, Proc] mailer_cc The new mailer_cc
    #   @return [String, Array<String>, Proc] CC email address(es) for notification email.
    attr_accessor :mailer_cc

    # @overload mailer_attachments
    #   Returns attachment specification(s) for notification emails
    #   @return [Hash, Array<Hash>, Proc, nil] Attachment specification(s) for notification emails.
    # @overload mailer_attachments=(value)
    #   Sets attachment specification(s) for notification emails
    #   @param [Hash, Array<Hash>, Proc, nil] mailer_attachments The new mailer_attachments
    #   @return [Hash, Array<Hash>, Proc, nil] Attachment specification(s) for notification emails.
    attr_accessor :mailer_attachments

    # @overload mailer
    #   Returns mailer class for email notification
    #   @return [String] Mailer class for email notification.
    # @overload mailer=(value)
    #   Sets mailer class for email notification
    #   @param [String] mailer The new mailer
    #   @return [String] Mailer class for email notification.
    attr_accessor :mailer

    # @overload parent_mailer
    #   Returns base mailer class for email notification
    #   @return [String] Base mailer class for email notification.
    # @overload parent_mailer=(value)
    #   Sets base mailer class for email notification
    #   @param [String] parent_mailer The new parent_mailer
    #   @return [String] Base mailer class for email notification.
    attr_accessor :parent_mailer

    # @overload parent_job
    #   Returns base job class for delayed notifications
    #   @return [String] Base job class for delayed notifications.
    # @overload parent_job=(value)
    #   Sets base job class for delayed notifications
    #   @param [String] parent_job The new parent_job
    #   @return [String] Base job class for delayed notifications.
    attr_accessor :parent_job

    # @overload parent_controller
    #   Returns base controller class for notifications_controller
    #   @return [String] Base controller class for notifications_controller.
    # @overload parent_controller=(value)
    #   Sets base controller class for notifications_controller
    #   @param [String] parent_controller The new parent_controller
    #   @return [String] Base controller class for notifications_controller.
    attr_accessor :parent_controller

    # @overload parent_channel
    #   Returns base channel class for notification_channel
    #   @return [String] Base channel class for notification_channel.
    # @overload parent_channel=(value)
    #   Sets base channel class for notification_channel
    #   @param [String] parent_channel The new parent_channel
    #   @return [String] Base channel class for notification_channel.
    attr_accessor :parent_channel

    # @overload authorize_target_request
    #   Returns proc to authorize requests to the controllers without Devise integration
    #   @return [Proc, nil] Proc to authorize requests to the controllers without Devise integration.
    # @overload authorize_target_request=(value)
    #   Sets proc to authorize requests to the controllers without Devise integration (NotificationsController, SubscriptionsController and their API controllers).
    #   The proc is called with the controller instance and the target of the request, and the request is rejected with HTTP 403 unless it returns true.
    #   The controllers reject every request with HTTP 403 when it is not configured.
    #   @example Allow only the signed-in user to access the user's own notifications
    #     config.authorize_target_request = ->(controller, target) { controller.current_user == target }
    #   @param [Proc, nil] authorize_target_request The new authorize_target_request
    #   @return [Proc, nil] Proc to authorize requests to the controllers without Devise integration.
    attr_accessor :authorize_target_request

    # @overload authorize_target_subscription
    #   Returns proc to authorize subscriptions to the Action Cable channels without Devise integration
    #   @return [Proc, nil] Proc to authorize subscriptions to the Action Cable channels without Devise integration.
    # @overload authorize_target_subscription=(value)
    #   Sets proc to authorize subscriptions to the Action Cable channels without Devise integration (NotificationChannel and NotificationApiChannel).
    #   The proc is called with the channel instance and the target of the subscription, and the subscription is rejected unless it returns true.
    #   The channels reject every subscription when it is not configured.
    #   @example Allow only the user identified by the connection to subscribe to the user's own notifications
    #     config.authorize_target_subscription = ->(channel, target) { channel.connection.current_user == target }
    #   @param [Proc, nil] authorize_target_subscription The new authorize_target_subscription
    #   @return [Proc, nil] Proc to authorize subscriptions to the Action Cable channels without Devise integration.
    attr_accessor :authorize_target_subscription

    # @overload current_target_for_request
    #   Returns proc to find the signed-in target for requests to the controllers without Devise integration
    #   @return [Proc, nil] Proc to find the signed-in target for requests to the controllers without Devise integration.
    # @overload current_target_for_request=(value)
    #   Sets proc to find the signed-in target for requests to the controllers without Devise integration.
    #   The proc is called with the controller instance and the target class when the request has no target_id parameters,
    #   such as with the :default_routes routing option, and it returns the signed-in target or nil.
    #   The controllers authorize the request with authorize_target_request also for the target.
    #   @example Use the user signed in with the authentication generator of Rails
    #     config.current_target_for_request = ->(controller, target_class) { Current.user }
    #   @param [Proc, nil] current_target_for_request The new current_target_for_request
    #   @return [Proc, nil] Proc to find the signed-in target for requests to the controllers without Devise integration.
    attr_accessor :current_target_for_request

    # @overload current_target_for_subscription
    #   Returns proc to find the signed-in target for subscriptions to the Action Cable channels without Devise integration
    #   @return [Proc, nil] Proc to find the signed-in target for subscriptions to the Action Cable channels without Devise integration.
    # @overload current_target_for_subscription=(value)
    #   Sets proc to find the signed-in target for subscriptions to the Action Cable channels without Devise integration.
    #   The proc is called with the channel instance and the target class when the subscription has no target_id parameters,
    #   and it returns the signed-in target or nil.
    #   The channels authorize the subscription with authorize_target_subscription also for the target.
    #   @example Use the user identified by the connection
    #     config.current_target_for_subscription = ->(channel, target_class) { channel.connection.current_user }
    #   @param [Proc, nil] current_target_for_subscription The new current_target_for_subscription
    #   @return [Proc, nil] Proc to find the signed-in target for subscriptions to the Action Cable channels without Devise integration.
    attr_accessor :current_target_for_subscription

    # @overload action_cable_reauthentication_interval
    #   Returns interval in seconds to authenticate subscribers of the Action Cable channels with Devise integration again
    #   @return [Integer, nil] Interval in seconds to authenticate subscribers again.
    # @overload action_cable_reauthentication_interval=(value)
    #   Sets interval in seconds to authenticate subscribers of the Action Cable channels with Devise integration (NotificationWithDeviseChannel and NotificationApiWithDeviseChannel) again.
    #   The channels stop streaming to subscribers whose session or token is no longer valid, e.g. after signing out or a password change.
    #   Set nil to authenticate them only when they subscribe. Default value is 300.
    #   Note that NotificationApiWithDeviseChannel stops streaming when the token is changed, e.g. with change_headers_on_each_request option of Devise Token Auth.
    #   @param [Integer, nil] action_cable_reauthentication_interval The new action_cable_reauthentication_interval
    #   @return [Integer, nil] Interval in seconds to authenticate subscribers again.
    attr_accessor :action_cable_reauthentication_interval

    # @overload mailer_templates_dir
    #   Returns custom mailer templates directory
    #   @return [String] Custom mailer templates directory.
    # @overload mailer_templates_dir=(value)
    #   Sets custom mailer templates directory
    #   @param [String] mailer_templates_dir The new custom mailer templates directory
    #   @return [String] Custom mailer templates directory.
    attr_accessor :mailer_templates_dir

    # @overload opened_index_limit
    #   Returns default limit to query for opened notifications
    #   @return [Integer] Default limit to query for opened notifications.
    # @overload opened_index_limit=(value)
    #   Sets default limit to query for opened notifications
    #   @param [Integer] opened_index_limit The new opened_index_limit
    #   @return [Integer] Default limit to query for opened notifications.
    attr_accessor :opened_index_limit

    # @overload active_job_queue
    #   Returns ActiveJob queue name for delayed notifications
    #   @return [Symbol] ActiveJob queue name for delayed notifications.
    # @overload active_job_queue=(value)
    #   Sets ActiveJob queue name for delayed notifications
    #   @param [Symbol] active_job_queue The new active_job_queue
    #   @return [Symbol] ActiveJob queue name for delayed notifications.
    attr_accessor :active_job_queue

    # @overload composite_key_delimiter
    #   Returns Delimiter of composite key for DynamoDB
    #   @return [String] Delimiter of composite key for DynamoDB.
    attr_reader :composite_key_delimiter

    # @overload store_with_associated_records
    #   Returns whether activity_notification stores notification records including associated records like target and notifiable
    #   @return [Boolean] Whether activity_notification stores Notification records including associated records like target and notifiable.
    attr_reader :store_with_associated_records

    # @overload action_cable_enabled
    #   Returns whether WebSocket subscription using ActionCable is enabled
    #   @return [Boolean] Whether WebSocket subscription using ActionCable is enabled.
    # @overload action_cable_enabled=(value)
    #   Sets whether WebSocket subscription using ActionCable is enabled
    #   @param [Boolean] action_cable_enabled The new action_cable_enabled
    #   @return [Boolean] Whether WebSocket subscription using ActionCable is enabled.
    attr_accessor :action_cable_enabled

    # @overload action_cable_api_enabled
    #   Returns whether WebSocket API subscription using ActionCable is enabled
    #   @return [Boolean] Whether WebSocket API subscription using ActionCable is enabled.
    # @overload action_cable_api_enabled=(value)
    #   Sets whether WebSocket API subscription using ActionCable is enabled
    #   @param [Boolean] action_cable_enabled The new action_cable_api_enabled
    #   @return [Boolean] Whether WebSocket API subscription using ActionCable is enabled.
    attr_accessor :action_cable_api_enabled

    # @overload action_cable_with_devise
    #   Returns whether activity_notification publishes WebSocket notifications using ActionCable only to authenticated target with Devise
    #   @return [Boolean] Whether activity_notification publishes WebSocket notifications using ActionCable only to authenticated target with Devise.
    # @overload action_cable_with_devise=(value)
    #   Sets whether activity_notification publishes WebSocket notifications using ActionCable only to authenticated target with Devise
    #   @param [Boolean] action_cable_with_devise The new action_cable_with_devise
    #   @return [Boolean] Whether activity_notification publishes WebSocket notifications using ActionCable only to authenticated target with Devise.
    attr_accessor :action_cable_with_devise

    # @overload notification_channel_prefix
    #   Returns notification channel prefix for ActionCable
    #   @return [String] Notification channel prefix for ActionCable.
    # @overload notification_channel_prefix=(value)
    #   Sets notification channel prefix for ActionCable
    #   @param [String] notification_channel_prefix The new notification_channel_prefix
    #   @return [String] Notification channel prefix for ActionCable.
    attr_accessor :notification_channel_prefix

    # @overload notification_api_channel_prefix
    #   Returns notification API channel prefix for ActionCable
    #   @return [String] Notification API channel prefix for ActionCable.
    # @overload notification_api_channel_prefix=(value)
    #   Sets notification API channel prefix for ActionCable
    #   @param [String] notification_api_channel_prefix The new notification_api_channel_prefix
    #   @return [String] Notification API channel prefix for ActionCable.
    attr_accessor :notification_api_channel_prefix

    # @overload rescue_optional_target_errors
    #   Returns whether activity_notification internally rescues optional target errors
    #   @return [Boolean] Whether activity_notification internally rescues optional target errors.
    # @overload rescue_optional_target_errors=(value)
    #   Sets whether activity_notification internally rescues optional target errors
    #   @param [Boolean] rescue_optional_target_errors The new rescue_optional_target_errors
    #   @return [Boolean] Whether activity_notification internally rescues optional target errors.
    attr_accessor :rescue_optional_target_errors

    # @overload restrict_api_response_fields
    #   Returns whether the REST API and the Action Cable API channel restrict embedded associated records to their id and printable_* method values
    #   @return [Boolean] Whether the REST API restricts embedded associated records to their id and printable_* method values.
    # @overload restrict_api_response_fields=(value)
    #   Sets whether the REST API and the Action Cable API channel restrict embedded associated records (target, notifiable, notifier, group, group members and subscription target) in JSON responses to their id and printable_* method values instead of all database columns. Stored copies of associated records with config.store_with_associated_records are removed from the JSON too. This avoids exposing columns the frontend does not need (e.g. authentication identifiers on an associated user record). Default value is true. Set false to embed all columns of associated records.
    #   @param [Boolean] restrict_api_response_fields The new restrict_api_response_fields
    #   @return [Boolean] Whether the REST API restricts embedded associated records to their id and printable_* method values.
    attr_accessor :restrict_api_response_fields

    # @overload api_group_members_limit
    #   Returns maximum number of group members embedded in each notification of the REST API and the Action Cable API channel
    #   @return [Integer, nil] Maximum number of embedded group members.
    # @overload api_group_members_limit=(value)
    #   Sets maximum number of group members embedded in each notification of the REST API and the Action Cable API channel. The latest group members are embedded up to this value. Set nil to embed all group members. Default value is 10.
    #   @param [Integer, nil] api_group_members_limit The new api_group_members_limit
    #   @return [Integer, nil] Maximum number of embedded group members.
    attr_accessor :api_group_members_limit

    # @overload max_index_limit
    #   Returns maximum number of records that notification and subscription index actions of the controllers return
    #   @return [Integer, nil] Maximum number of records that index actions return.
    # @overload max_index_limit=(value)
    #   Sets maximum number of records that notification and subscription index actions of the controllers return. The limit request parameter is capped by this value, and this value is used when the limit parameter is not specified. Set nil to remove the cap.
    #   @param [Integer, nil] max_index_limit The new max_index_limit
    #   @return [Integer, nil] Maximum number of records that index actions return.
    attr_accessor :max_index_limit

    # Initialize configuration for ActivityNotification.
    # These configuration can be overridden in initializer.
    # @return [Config] A new instance of Config
    def initialize
      @enabled                                  = true
      @orm                                      = :active_record
      @notification_table_name                  = 'notifications'
      @subscription_table_name                  = 'subscriptions'
      @email_enabled                            = false
      @subscription_enabled                     = false
      @subscribe_as_default                     = true
      @subscribe_to_email_as_default            = nil
      @subscribe_to_optional_targets_as_default = nil
      @mailer_sender                            = nil
      @mailer_cc                                = nil
      @mailer_attachments                       = nil
      @mailer                                   = 'ActivityNotification::Mailer'
      @parent_mailer                            = 'ActionMailer::Base'
      @parent_job                               = 'ActiveJob::Base'
      @parent_controller                        = 'ApplicationController'
      @parent_channel                           = 'ActionCable::Channel::Base'
      @authorize_target_request                 = nil
      @authorize_target_subscription            = nil
      @current_target_for_request               = nil
      @current_target_for_subscription          = nil
      @action_cable_reauthentication_interval   = 300
      @mailer_templates_dir                     = 'activity_notification/mailer'
      @opened_index_limit                       = 10
      @active_job_queue                         = :activity_notification
      @composite_key_delimiter                  = '#'
      @store_with_associated_records            = false
      @action_cable_enabled                     = false
      @action_cable_api_enabled                 = false
      @action_cable_with_devise                 = false
      @notification_channel_prefix              = 'activity_notification_channel'
      @notification_api_channel_prefix          = 'activity_notification_api_channel'
      @rescue_optional_target_errors            = true
      @restrict_api_response_fields             = true
      @api_group_members_limit                  = 10
      @max_index_limit                          = 1000
    end

    # Sets ORM name for ActivityNotification (:active_record, :mongoid or :dynamodb)
    # @param [Symbol, String] orm The new ORM name for ActivityNotification (:active_record, :mongoid or :dynamodb)
    # @return [Symbol] ORM name for ActivityNotification (:active_record, :mongoid or :dynamodb).
    def orm=(orm)
      @orm = orm.to_sym
      validate_composite_key_delimiter
    end

    # Sets whether ActivityNotification is enabled.
    # This option is deprecated and has no effect. Setting it false raises ActivityNotification::ConfigError.
    # @param [Boolean] enabled The new enabled
    # @return [Boolean] Whether ActivityNotification is enabled.
    # @raise [ActivityNotification::ConfigError] When it is set false
    def enabled=(enabled)
      unless enabled
        raise ActivityNotification::ConfigError, "config.enabled has no effect, and setting it false does not turn off activity_notification. Remove config.enabled from your initializer."
      end
      @enabled = enabled
    end

    # Sets delimiter of composite key for DynamoDB.
    # A delimiter that can occur in class names raises ActivityNotification::ConfigError with Dynamoid ORM.
    # @param [String] composite_key_delimiter The new delimiter of composite key for DynamoDB
    # @return [String] Delimiter of composite key for DynamoDB.
    # @raise [ActivityNotification::ConfigError] When the delimiter can occur in class names with Dynamoid ORM
    def composite_key_delimiter=(composite_key_delimiter)
      @composite_key_delimiter = composite_key_delimiter
      validate_composite_key_delimiter
    end

    # Sets whether activity_notification stores notification records including associated records like target and notifiable.
    # This store_with_associated_records option can be set true only when you use mongoid or dynamoid ORM.
    # @param [Boolean] store_with_associated_records The new store_with_associated_records
    # @return [Boolean] Whether activity_notification stores notification records including associated records like target and notifiable.
    def store_with_associated_records=(store_with_associated_records)
      if store_with_associated_records && [:mongoid, :dynamoid].exclude?(@orm) then raise ActivityNotification::ConfigError, "config.store_with_associated_records can be set true only when you use mongoid or dynamoid ORM." end
      @store_with_associated_records = store_with_associated_records
    end

    # Raises ActivityNotification::ConfigError when the delimiter of composite key can occur in class names with Dynamoid ORM.
    # Such a delimiter can make composite keys of namespaced models resolve to other models, e.g. 'Team::Member:1' with ':' to Team 1.
    # @return [void]
    # @raise [ActivityNotification::ConfigError] When the delimiter can occur in class names with Dynamoid ORM
    def validate_composite_key_delimiter
      return unless @orm == :dynamoid && (@composite_key_delimiter.to_s.empty? || @composite_key_delimiter.to_s.match?(/\A[A-Za-z0-9_:]+\z/))
      raise ActivityNotification::ConfigError, "config.composite_key_delimiter #{@composite_key_delimiter.inspect} can occur in class names, which can make composite keys of namespaced models resolve to other models with Dynamoid ORM. Use a delimiter such as '#' (default)."
    end
    private :validate_composite_key_delimiter

    # Returns default email subscription value to use when the subscription record does not configured
    # @return [Boolean] Default email subscription value to use when the subscription record does not configured.
    def subscribe_to_email_as_default
      return false unless @subscribe_as_default

      @subscribe_to_email_as_default.nil? ? @subscribe_as_default : @subscribe_to_email_as_default
    end

    # Returns default optional target subscription value to use when the subscription record does not configured
    # @return [Boolean] Default optional target subscription value to use when the subscription record does not configured.
    def subscribe_to_optional_targets_as_default
      return false unless @subscribe_as_default

      @subscribe_to_optional_targets_as_default.nil? ? @subscribe_as_default : @subscribe_to_optional_targets_as_default
    end
  end
end
