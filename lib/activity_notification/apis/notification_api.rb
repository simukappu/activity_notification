require 'activity_notification/apis/cascading_notification_api'

module ActivityNotification
  # Defines API for notification included in Notification model.
  module NotificationApi
    extend ActiveSupport::Concern
    include CascadingNotificationApi

    # Maximum length of event keys, which the unique index of event keys covers
    MAX_EVENT_KEY_LENGTH = 191

    included do
      # Defines store_notification as private clas method
      private_class_method :store_notification

      # Result of storing the notification with :event_key option.
      # :created for a new notification, :duplicated for an existing notification of the same event,
      # :updated for an existing notification updated with a newer event version, and :stale for an existing notification not updated with an older event version.
      # nil for notifications without :event_key option.
      # @return [Symbol, nil] Result of storing the notification of the event
      attr_accessor :event_result

      # Defines mailer class to send notification
      set_notification_mailer

      # :nocov:
      unless ActivityNotification.config.orm == :dynamoid
        # Selects all notification index.
        #   ActivityNotification::Notification.all_index!
        # is defined same as
        #   ActivityNotification::Notification.group_owners_only.latest_order
        # @scope class
        # @example Get all notification index of the @user
        #   @notifications = @user.notifications.all_index!
        #   @notifications = @user.notifications.group_owners_only.latest_order
        # @param [Boolean] reverse If notification index will be ordered as earliest first
        # @param [Boolean] with_group_members If notification index will include group members
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :all_index!,                        ->(reverse = false, with_group_members = false) {
          target_index = with_group_members ? self : group_owners_only
          reverse ? target_index.earliest_order : target_index.latest_order
        }

        # Selects unopened notification index.
        #   ActivityNotification::Notification.unopened_index
        # is defined same as
        #   ActivityNotification::Notification.unopened_only.group_owners_only.latest_order
        # @scope class
        # @example Get unopened notification index of the @user
        #   @notifications = @user.notifications.unopened_index
        #   @notifications = @user.notifications.unopened_only.group_owners_only.latest_order
        # @param [Boolean] reverse If notification index will be ordered as earliest first
        # @param [Boolean] with_group_members If notification index will include group members
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :unopened_index,                    ->(reverse = false, with_group_members = false) {
          target_index = with_group_members ? unopened_only : unopened_only.group_owners_only
          reverse ? target_index.earliest_order : target_index.latest_order
        }

        # Selects unopened notification index.
        #   ActivityNotification::Notification.opened_index(limit)
        # is defined same as
        #   ActivityNotification::Notification.opened_only(limit).group_owners_only.latest_order
        # @scope class
        # @example Get unopened notification index of the @user with limit 10
        #   @notifications = @user.notifications.opened_index(10)
        #   @notifications = @user.notifications.opened_only(10).group_owners_only.latest_order
        # @param [Integer] limit Limit to query for opened notifications
        # @param [Boolean] reverse If notification index will be ordered as earliest first
        # @param [Boolean] with_group_members If notification index will include group members
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :opened_index,                      ->(limit, reverse = false, with_group_members = false) {
          target_index = with_group_members ? opened_only(limit) : opened_only(limit).group_owners_only
          reverse ? target_index.earliest_order : target_index.latest_order
        }

        # Selects filtered notifications by target_type.
        # @example Get filtered unopened notification of User as target type
        #   @notifications = ActivityNotification.Notification.unopened_only.filtered_by_target_type('User')
        # @scope class
        # @param [String] target_type Target type for filter
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :filtered_by_target_type,           ->(target_type) { where(target_type: target_type) }

        # Selects filtered notifications by notifiable_type.
        # @example Get filtered unopened notification of the @user for Comment notifiable class
        #   @notifications = @user.notifications.unopened_only.filtered_by_type('Comment')
        # @scope class
        # @param [String] notifiable_type Notifiable type for filter
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :filtered_by_type,                  ->(notifiable_type) { where(notifiable_type: notifiable_type) }

        # Selects filtered notifications by key.
        # @example Get filtered unopened notification of the @user with key 'comment.reply'
        #   @notifications = @user.notifications.unopened_only.filtered_by_key('comment.reply')
        # @scope class
        # @param [String] key Key of the notification for filter
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :filtered_by_key,                   ->(key) { where(key: key) }

        # Selects filtered notifications by notifiable_type, group or key with filter options.
        # @example Get filtered unopened notification of the @user for Comment notifiable class
        #   @notifications = @user.notifications.unopened_only.filtered_by_options({ filtered_by_type: 'Comment' })
        # @example Get filtered unopened notification of the @user for @article as group
        #   @notifications = @user.notifications.unopened_only.filtered_by_options({ filtered_by_group: @article })
        # @example Get filtered unopened notification of the @user for Article instance id=1 as group
        #   @notifications = @user.notifications.unopened_only.filtered_by_options({ filtered_by_group_type: 'Article', filtered_by_group_id: '1' })
        # @example Get filtered unopened notification of the @user with key 'comment.reply'
        #   @notifications = @user.notifications.unopened_only.filtered_by_options({ filtered_by_key: 'comment.reply' })
        # @example Get filtered unopened notification of the @user for Comment notifiable class with key 'comment.reply'
        #   @notifications = @user.notifications.unopened_only.filtered_by_options({ filtered_by_type: 'Comment', filtered_by_key: 'comment.reply' })
        # @example Get custom filtered notification of the @user
        #   @notifications = @user.notifications.unopened_only.filtered_by_options({ custom_filter: ["created_at >= ?", time.hour.ago] })
        # @scope class
        # @param [Hash] options Options for filter
        # @option options [String]     :filtered_by_type       (nil) Notifiable type for filter
        # @option options [Object]     :filtered_by_group      (nil) Group instance for filter
        # @option options [String]     :filtered_by_group_type (nil) Group type for filter, valid with :filtered_by_group_id
        # @option options [String]     :filtered_by_group_id   (nil) Group instance id for filter, valid with :filtered_by_group_type
        # @option options [String]     :filtered_by_key        (nil) Key of the notification for filter
        # @option options [String]     :later_than             (nil) ISO 8601 format time to filter notification index later than specified time
        # @option options [String]     :earlier_than           (nil) ISO 8601 format time to filter notification index earlier than specified time
        # @option options [Array|Hash] :custom_filter          (nil) Custom notification filter (e.g. ["created_at >= ?", time.hour.ago] with ActiveRecord or {:created_at.gt => time.hour.ago} with Mongoid)
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of filtered notifications
        scope :filtered_by_options,               ->(options = {}) {
          options = ActivityNotification.cast_to_indifferent_hash(options)
          filtered_notifications = all
          if options.has_key?(:filtered_by_type)
            filtered_notifications = filtered_notifications.filtered_by_type(options[:filtered_by_type])
          end
          if options.has_key?(:filtered_by_group)
            filtered_notifications = filtered_notifications.filtered_by_group(options[:filtered_by_group])
          end
          if options.has_key?(:filtered_by_group_type) && options.has_key?(:filtered_by_group_id)
            filtered_notifications = filtered_notifications
                                     .where(group_type: options[:filtered_by_group_type], group_id: options[:filtered_by_group_id])
          end
          if options.has_key?(:filtered_by_key)
            filtered_notifications = filtered_notifications.filtered_by_key(options[:filtered_by_key])
          end
          if options.has_key?(:later_than)
            filtered_notifications = filtered_notifications.later_than(Time.iso8601(options[:later_than]))
          end
          if options.has_key?(:earlier_than)
            filtered_notifications = filtered_notifications.earlier_than(Time.iso8601(options[:earlier_than]))
          end
          if options.has_key?(:custom_filter)
            filtered_notifications = filtered_notifications.where(ActivityNotification.validate_custom_filter(options[:custom_filter]))
          end
          filtered_notifications
        }

        # Orders by latest (newest) first as created_at: :desc.
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of notifications ordered by latest first
        scope :latest_order,                      -> { order(created_at: :desc) }

        # Orders by earliest (older) first as created_at: :asc.
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of notifications ordered by earliest first
        scope :earliest_order,                    -> { order(created_at: :asc) }

        # Orders by latest (newest) first as created_at: :desc.
        # This method is to be overridden in implementation for each ORM.
        # @param [Boolean] reverse If notifications will be ordered as earliest first
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of ordered notifications
        scope :latest_order!,                     ->(reverse = false) { reverse ? earliest_order : latest_order }

        # Orders by earliest (older) first as created_at: :asc.
        # This method is to be overridden in implementation for each ORM.
        # @return [ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] Database query of notifications ordered by earliest first
        scope :earliest_order!,                   -> { earliest_order }

        # Returns latest notification instance.
        # @return [Notification] Latest notification instance
        def self.latest
          latest_order.first
        end

        # Returns earliest notification instance.
        # @return [Notification] Earliest notification instance
        def self.earliest
          earliest_order.first
        end

        # Returns latest notification instance.
        # This method is to be overridden in implementation for each ORM.
        # @return [Notification] Latest notification instance
        def self.latest!
          latest
        end

        # Returns earliest notification instance.
        # This method is to be overridden in implementation for each ORM.
        # @return [Notification] Earliest notification instance
        def self.earliest!
          earliest
        end

        # Selects unique keys from query for notifications.
        # @return [Array<String>] Array of notification unique keys
        def self.uniq_keys
          ## select method cannot be chained with order by other columns like created_at
          # select(:key).distinct.pluck(:key)
          ## distinct method cannot keep original sort
          # distinct(:key)
          pluck(:key).uniq
        end
      end
      # :nocov:
    end

    class_methods do
      # Returns options to embed associated records in notification JSON of the REST API and the Action Cable API channel.
      # Embedded records are restricted to their id and printable_* method values when config.restrict_api_response_fields is enabled.
      #
      # @return [Hash] Options for include option of as_json
      def api_json_include_options
        include_options = if ActivityNotification.config.restrict_api_response_fields
          {
            target: { only: [:id], methods: [:printable_type, :printable_target_name] },
            notifiable: { only: [:id], methods: [:printable_type] },
            group: { only: [:id], methods: [:printable_type, :printable_group_name] },
            notifier: { only: [:id], methods: [:printable_type, :printable_notifier_name] },
            group_members: { only: [:id] }
          }
        else
          {
            target: { methods: [:printable_type, :printable_target_name] },
            notifiable: { methods: [:printable_type] },
            group: { methods: [:printable_type, :printable_group_name] },
            notifier: { methods: [:printable_type, :printable_notifier_name] },
            group_members: {}
          }
        end
        # Group members are embedded by api_json with config.api_group_members_limit
        ActivityNotification.config.api_group_members_limit.nil? ? include_options : include_options.except(:group_members)
      end

      # Returns notification JSON of the REST API and the Action Cable API channel.
      # Embeds the latest group members up to config.api_group_members_limit when it is configured.
      #
      # @param [Notification] notification Notification to render
      # @param [Hash] options Options for as_json
      # @return [Hash] JSON of the notification
      def api_json(notification, options = {})
        json = notification.as_json(options)
        group_members_limit = ActivityNotification.config.api_group_members_limit
        unless group_members_limit.nil?
          group_members_options = ActivityNotification.config.restrict_api_response_fields ? { only: [:id] } : {}
          json['group_members'] = notification.group_members.latest_order.limit(group_members_limit).to_a.as_json(group_members_options)
        end
        json
      end

      # Returns attributes to remove from notification JSON of the REST API and the Action Cable API channel.
      # Stored copies of associated records (config.store_with_associated_records with Mongoid or Dynamoid) are removed
      # when config.restrict_api_response_fields is enabled, since they hold all attributes of the associated records.
      #
      # @return [Array<Symbol>] Attributes for except option of as_json
      def api_json_except_options
        ActivityNotification.config.restrict_api_response_fields ?
          [:stored_target, :stored_notifiable, :stored_group, :stored_notifier, :stored_group_members] : []
      end

      # Generates notifications to configured targets with notifiable model.
      #
      # @example Use with target_type as Symbol
      #   ActivityNotification::Notification.notify :users, @comment
      # @example Use with target_type as String
      #   ActivityNotification::Notification.notify 'User', @comment
      # @example Use with target_type as Class
      #   ActivityNotification::Notification.notify User, @comment
      # @example Use with options
      #   ActivityNotification::Notification.notify :users, @comment, key: 'custom.comment', group: @comment.article
      #   ActivityNotification::Notification.notify :users, @comment, parameters: { reply_to: @comment.reply_to }, send_later: false
      #
      # @param [Symbol, String, Class] target_type Type of target
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [String]                  :key                      (notifiable.default_notification_key) Key of the notification
      # @option options [Object]                  :group                    (nil)                                 Group unit of the notifications
      # @option options [ActiveSupport::Duration] :group_expiry_delay       (nil)                                 Expiry period of a notification group
      # @option options [Object]                  :notifier                 (nil)                                 Notifier of the notifications
      # @option options [Hash]                    :parameters               ({})                                  Additional parameters of the notifications
      # @option options [Boolean]                 :notify_later             (false)                               Whether it generates notifications asynchronously
      # @option options [Boolean]                 :send_email               (true)                                Whether it sends notification email
      # @option options [Boolean]                 :send_later               (true)                                Whether it sends notification email asynchronously
      # @option options [Boolean]                 :publish_optional_targets (true)                                Whether it publishes notification to optional targets
      # @option options [Boolean]                 :pass_full_options        (false)                               Whether it passes full options to notifiable.notification_targets, not a key only
      # @option options [Hash<String, Hash>]      :optional_targets         ({})                                  Options for optional targets, keys are optional target name (:amazon_sns or :slack etc.) and values are options
      # @option options [String]                  :event_key                (nil)                                 Key of the event to generate only one notification for each target and event. See {ActivityNotification::NotificationApi::ClassMethods#notify_to}
      # @option options [Integer]                 :event_version            (nil)                                 Version of the event to update the notification only with a newer event
      # @option options [Boolean]                 :update_existing          (false)                               Whether it updates the parameters of the existing notification of the event with a newer :event_version
      # @return [Array<Notification>] Array of generated notifications
      def notify(target_type, notifiable, options = {})
        if options[:notify_later]
          notify_later(target_type, notifiable, options)
        else
          targets = notifiable.notification_targets(target_type, options[:pass_full_options] ? options : options[:key])
          # Merge targets from instance-level subscriptions and deduplicate
          instance_targets = notifiable.instance_subscription_targets(target_type, options[:key])
          targets = merge_targets(targets, instance_targets)
          # Optimize blank check to avoid loading all records for ActiveRecord relations
          unless targets_empty?(targets)
            notify_all(targets, notifiable, options)
          end
        end
      end
      alias_method :notify_now, :notify

      # Generates notifications to configured targets with notifiable model later by ActiveJob queue.
      #
      # @example Use with target_type as Symbol
      #   ActivityNotification::Notification.notify_later :users, @comment
      # @example Use with target_type as String
      #   ActivityNotification::Notification.notify_later 'User', @comment
      # @example Use with target_type as Class
      #   ActivityNotification::Notification.notify_later User, @comment
      # @example Use with options
      #   ActivityNotification::Notification.notify_later :users, @comment, key: 'custom.comment', group: @comment.article
      #   ActivityNotification::Notification.notify_later :users, @comment, parameters: { reply_to: @comment.reply_to }, send_later: false
      #
      # @param [Symbol, String, Class] target_type Type of target
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [String]                  :key                      (notifiable.default_notification_key) Key of the notification
      # @option options [Object]                  :group                    (nil)                                 Group unit of the notifications
      # @option options [ActiveSupport::Duration] :group_expiry_delay       (nil)                                 Expiry period of a notification group
      # @option options [Object]                  :notifier                 (nil)                                 Notifier of the notifications
      # @option options [Hash]                    :parameters               ({})                                  Additional parameters of the notifications
      # @option options [Boolean]                 :send_email               (true)                                Whether it sends notification email
      # @option options [Boolean]                 :send_later               (true)                                Whether it sends notification email asynchronously
      # @option options [Boolean]                 :publish_optional_targets (true)                                Whether it publishes notification to optional targets
      # @option options [Boolean]                 :pass_full_options        (false)                               Whether it passes full options to notifiable.notification_targets, not a key only
      # @option options [Hash<String, Hash>]      :optional_targets         ({})                                  Options for optional targets, keys are optional target name (:amazon_sns or :slack etc.) and values are options
      # @option options [String]                  :event_key                (nil)                                 Key of the event to generate only one notification for each target and event. See {ActivityNotification::NotificationApi::ClassMethods#notify_to}
      # @option options [Integer]                 :event_version            (nil)                                 Version of the event to update the notification only with a newer event
      # @option options [Boolean]                 :update_existing          (false)                               Whether it updates the parameters of the existing notification of the event with a newer :event_version
      # @return [Array<Notification>] Array of generated notifications
      def notify_later(target_type, notifiable, options = {})
        target_type = target_type.to_s if target_type.is_a? Symbol
        options.delete(:notify_later)
        ActivityNotification::NotifyJob.perform_later(target_type, notifiable, options)
      end

      # Generates notifications to specified targets.
      #
      # For large target collections, this method uses batch processing to reduce memory consumption:
      # - ActiveRecord::Relation: Uses find_each (loads in batches of 1000 records)
      # - Mongoid::Criteria: Uses each with cursor batching
      # - Arrays: Standard iteration (already in memory)
      #
      # @example Notify to all users (with ActiveRecord relation for memory efficiency)
      #   ActivityNotification::Notification.notify_all User.all, @comment
      # @example Notify to all users with custom batch size
      #   ActivityNotification::Notification.notify_all User.all, @comment, batch_size: 500
      #
      # @param [ActiveRecord::Relation, Mongoid::Criteria, Array<Object>] targets Targets to send notifications
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [String]                  :key                      (notifiable.default_notification_key) Key of the notification
      # @option options [Object]                  :group                    (nil)                                 Group unit of the notifications
      # @option options [ActiveSupport::Duration] :group_expiry_delay       (nil)                                 Expiry period of a notification group
      # @option options [Object]                  :notifier                 (nil)                                 Notifier of the notifications
      # @option options [Hash]                    :parameters               ({})                                  Additional parameters of the notifications
      # @option options [Boolean]                 :notify_later             (false)                               Whether it generates notifications asynchronously
      # @option options [Boolean]                 :send_email               (true)                                Whether it sends notification email
      # @option options [Boolean]                 :send_later               (true)                                Whether it sends notification email asynchronously
      # @option options [Boolean]                 :publish_optional_targets (true)                                Whether it publishes notification to optional targets
      # @option options [Integer]                 :batch_size               (1000)                                Batch size for ActiveRecord find_each (optional)
      # @option options [Hash<String, Hash>]      :optional_targets         ({})                                  Options for optional targets, keys are optional target name (:amazon_sns or :slack etc.) and values are options
      # @option options [String]                  :event_key                (nil)                                 Key of the event to generate only one notification for each target and event. See {ActivityNotification::NotificationApi::ClassMethods#notify_to}
      # @option options [Integer]                 :event_version            (nil)                                 Version of the event to update the notification only with a newer event
      # @option options [Boolean]                 :update_existing          (false)                               Whether it updates the parameters of the existing notification of the event with a newer :event_version
      # @return [Array<Notification>] Array of generated notifications
      def notify_all(targets, notifiable, options = {})
        if options[:notify_later]
          notify_all_later(targets, notifiable, options)
        else
          # Optimize for large ActiveRecord relations by using batch processing
          process_targets_in_batches(targets, notifiable, options)
        end
      end
      alias_method :notify_all_now, :notify_all

      # Generates notifications to specified targets later by ActiveJob queue.
      #
      # Note: When passing ActiveRecord relations or Mongoid criteria to async jobs,
      # they may be serialized to arrays before job execution, which can consume memory
      # for large target sets. For very large datasets (10,000+ records), consider using
      # notify_later with target_type instead, which generates notifications asynchronously
      # without loading all targets upfront:
      #   ActivityNotification::Notification.notify(:users, @comment, notify_later: true)
      #
      # @example Notify to all users later
      #   ActivityNotification::Notification.notify_all_later User.all, @comment
      #
      # @param [ActiveRecord::Relation, Mongoid::Criteria, Array<Object>] targets Targets to send notifications
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [String]                  :key                      (notifiable.default_notification_key) Key of the notification
      # @option options [Object]                  :group                    (nil)                                 Group unit of the notifications
      # @option options [ActiveSupport::Duration] :group_expiry_delay       (nil)                                 Expiry period of a notification group
      # @option options [Object]                  :notifier                 (nil)                                 Notifier of the notifications
      # @option options [Hash]                    :parameters               ({})                                  Additional parameters of the notifications
      # @option options [Boolean]                 :send_email               (true)                                Whether it sends notification email
      # @option options [Boolean]                 :send_later               (true)                                Whether it sends notification email asynchronously
      # @option options [Boolean]                 :publish_optional_targets (true)                                Whether it publishes notification to optional targets
      # @option options [Hash<String, Hash>]      :optional_targets         ({})                                  Options for optional targets, keys are optional target name (:amazon_sns or :slack etc.) and values are options
      # @option options [String]                  :event_key                (nil)                                 Key of the event to generate only one notification for each target and event. See {ActivityNotification::NotificationApi::ClassMethods#notify_to}
      # @option options [Integer]                 :event_version            (nil)                                 Version of the event to update the notification only with a newer event
      # @option options [Boolean]                 :update_existing          (false)                               Whether it updates the parameters of the existing notification of the event with a newer :event_version
      # @return [Array<Notification>] Array of generated notifications
      def notify_all_later(targets, notifiable, options = {})
        options.delete(:notify_later)
        ActivityNotification::NotifyAllJob.perform_later(targets, notifiable, options)
      end

      # Generates notifications to one target.
      #
      # With :event_key option, it generates only one notification for each target and event.
      # When the target already has the notification of the event, it returns the existing notification without sending email or publishing to optional targets.
      # With :update_existing option, it updates the parameters of the existing notification and broadcasts it to Action Cable channels again,
      # only when :event_version is greater than the stored version. {#event_result} of the returned notification tells the result.
      #
      # @example Notify to one user
      #   ActivityNotification::Notification.notify_to @comment.author, @comment
      #
      # @example Notify progress of an agent run, and update the notification with newer progress
      #   ActivityNotification::Notification.notify_to @agent_run.user, @agent_run, key: 'agent_run.progress',
      #     event_key: "agent_run/#{@agent_run.id}/progress", parameters: { progress: 60 }, event_version: 3, update_existing: true
      #
      # @param [Object] target Target to send notifications
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [String]                  :key                      (notifiable.default_notification_key) Key of the notification
      # @option options [Object]                  :group                    (nil)                                 Group unit of the notifications
      # @option options [ActiveSupport::Duration] :group_expiry_delay       (nil)                                 Expiry period of a notification group
      # @option options [Object]                  :notifier                 (nil)                                 Notifier of the notifications
      # @option options [Hash]                    :parameters               ({})                                  Additional parameters of the notifications
      # @option options [Boolean]                 :notify_later             (false)                               Whether it generates notifications asynchronously
      # @option options [Boolean]                 :send_email               (true)                                Whether it sends notification email
      # @option options [Boolean]                 :send_later               (true)                                Whether it sends notification email asynchronously
      # @option options [Boolean]                 :publish_optional_targets (true)                                Whether it publishes notification to optional targets
      # @option options [Hash<String, Hash>]      :optional_targets         ({})                                  Options for optional targets, keys are optional target name (:amazon_sns or :slack etc.) and values are options
      # @option options [String]                  :event_key                (nil)                                 Key of the event to generate only one notification for each target and event. See {ActivityNotification::NotificationApi::ClassMethods#notify_to}
      # @option options [Integer]                 :event_version            (nil)                                 Version of the event to update the notification only with a newer event
      # @option options [Boolean]                 :update_existing          (false)                               Whether it updates the parameters of the existing notification of the event with a newer :event_version
      # @return [Notification] Generated notification instance
      def notify_to(target, notifiable, options = {})
        if options[:notify_later]
          notify_later_to(target, notifiable, options)
        else
          send_email               = options.has_key?(:send_email)               ? options[:send_email]               : true
          send_later               = options.has_key?(:send_later)               ? options[:send_later]               : true
          publish_optional_targets = options.has_key?(:publish_optional_targets) ? options[:publish_optional_targets] : true
          # Generate notification
          notification = generate_notification(target, notifiable, options)
          case notification&.event_result
          when nil, :created
            # Send notification email
            if notification.present? && send_email
              notification.send_notification_email({ send_later: send_later })
            end
            # Publish to optional targets
            if notification.present? && publish_optional_targets
              notification.publish_to_optional_targets(options[:optional_targets] || {})
            end
          when :updated
            # Broadcast the updated notification to Action Cable channels only
            if publish_optional_targets
              notification.publish_to_optional_targets(options[:optional_targets] || {}, only: action_cable_optional_target_classes)
            end
          end
          # Return generated, existing or updated notification
          notification
        end
      end
      alias_method :notify_now_to, :notify_to

      # Generates notifications to one target later by ActiveJob queue.
      #
      # @example Notify to one user later
      #   ActivityNotification::Notification.notify_later_to @comment.author, @comment
      #
      # @param [Object] target Target to send notifications
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [String]                  :key                      (notifiable.default_notification_key) Key of the notification
      # @option options [Object]                  :group                    (nil)                                 Group unit of the notifications
      # @option options [ActiveSupport::Duration] :group_expiry_delay       (nil)                                 Expiry period of a notification group
      # @option options [Object]                  :notifier                 (nil)                                 Notifier of the notifications
      # @option options [Hash]                    :parameters               ({})                                  Additional parameters of the notifications
      # @option options [Boolean]                 :send_email               (true)                                Whether it sends notification email
      # @option options [Boolean]                 :send_later               (true)                                Whether it sends notification email asynchronously
      # @option options [Boolean]                 :publish_optional_targets (true)                                Whether it publishes notification to optional targets
      # @option options [Hash<String, Hash>]      :optional_targets         ({})                                  Options for optional targets, keys are optional target name (:amazon_sns or :slack etc.) and values are options
      # @option options [String]                  :event_key                (nil)                                 Key of the event to generate only one notification for each target and event. See {ActivityNotification::NotificationApi::ClassMethods#notify_to}
      # @option options [Integer]                 :event_version            (nil)                                 Version of the event to update the notification only with a newer event
      # @option options [Boolean]                 :update_existing          (false)                               Whether it updates the parameters of the existing notification of the event with a newer :event_version
      # @return [Notification] Generated notification instance
      def notify_later_to(target, notifiable, options = {})
        options.delete(:notify_later)
        ActivityNotification::NotifyToJob.perform_later(target, notifiable, options)
      end

      # Generates a notification
      # @param [Object] target Target to send notification
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notification
      # @option options [String]  :key        (notifiable.default_notification_key) Key of the notification
      # @option options [Object]  :group      (nil)                                 Group unit of the notifications
      # @option options [Object]  :notifier   (nil)                                 Notifier of the notifications
      # @option options [Hash]    :parameters ({})                                  Additional parameters of the notifications
      def generate_notification(target, notifiable, options = {})
        key = options[:key] || notifiable.default_notification_key
        if target.subscribes_to_notification?(key, notifiable: notifiable)
          # Store notification
          notification = store_notification(target, notifiable, key, options)
        end
      end

      # Opens all notifications of the target.
      #
      # @param [Object] target Target of the notifications to open
      # @param [Hash] options Options for opening notifications
      # @option options [DateTime] :opened_at              (Time.current) Time to set to opened_at of the notification record
      # @option options [String]   :filtered_by_type       (nil)          Notifiable type for filter
      # @option options [Object]   :filtered_by_group      (nil)          Group instance for filter
      # @option options [String]   :filtered_by_group_type (nil)          Group type for filter, valid with :filtered_by_group_id
      # @option options [String]   :filtered_by_group_id   (nil)          Group instance id for filter, valid with :filtered_by_group_type
      # @option options [String]   :filtered_by_key        (nil)          Key of the notification for filter
      # @option options [String]   :later_than             (nil)          ISO 8601 format time to filter notification index later than specified time
      # @option options [String]   :earlier_than           (nil)          ISO 8601 format time to filter notification index earlier than specified time
      # @option options [Array]    :ids                    (nil)          Array of specific notification IDs to open
      # @return [Array<Notification>] Opened notification records
      def open_all_of(target, options = {})
        opened_at = options[:opened_at] || Time.current
        target_unopened_notifications = target.notifications.unopened_only.filtered_by_options(options)
        # If specific IDs are provided, filter by them
        if options[:ids].present?
          # :nocov:
          case ActivityNotification.config.orm
          when :mongoid
            target_unopened_notifications = target_unopened_notifications.where(id: { '$in' => options[:ids] })
          when :dynamoid
            target_unopened_notifications = target_unopened_notifications.where('id.in': options[:ids])
          else # :active_record
            target_unopened_notifications = target_unopened_notifications.where(id: options[:ids])
          end
          # :nocov:
        end
        opened_notifications = target_unopened_notifications.to_a.map { |n| n.opened_at = opened_at; n }
        target_unopened_notifications.update_all(opened_at: opened_at)
        opened_notifications
      end

      # Destroys all notifications of the target matching the filter criteria.
      #
      # @param [Object] target Target of the notifications to destroy
      # @param [Hash] options Options for filtering notifications to destroy
      # @option options [String]   :filtered_by_type       (nil) Notifiable type for filter
      # @option options [Object]   :filtered_by_group      (nil) Group instance for filter  
      # @option options [String]   :filtered_by_group_type (nil) Group type for filter, valid with :filtered_by_group_id
      # @option options [String]   :filtered_by_group_id   (nil) Group instance id for filter, valid with :filtered_by_group_type
      # @option options [String]   :filtered_by_key        (nil) Key of the notification for filter
      # @option options [String]   :later_than             (nil) ISO 8601 format time to filter notifications later than specified time
      # @option options [String]   :earlier_than           (nil) ISO 8601 format time to filter notifications earlier than specified time
      # @option options [Array]    :ids                    (nil) Array of specific notification IDs to destroy
      # @return [Array<Notification>] Destroyed notification records
      def destroy_all_of(target, options = {})
        target_notifications = target.notifications.filtered_by_options(options)
        # If specific IDs are provided, filter by them
        if options[:ids].present?
          # :nocov:
          case ActivityNotification.config.orm
          when :mongoid
            target_notifications = target_notifications.where(id: { '$in' => options[:ids] })
          when :dynamoid
            target_notifications = target_notifications.where('id.in': options[:ids])
          else # :active_record
            target_notifications = target_notifications.where(id: options[:ids])
          end
          # :nocov:
        end
        # Get the notifications before destroying them for return value
        destroyed_notifications = target_notifications.to_a
        target_notifications.destroy_all
        destroyed_notifications
      end

      # Returns if group member of the notifications exists.
      # This method is designed to be called from controllers or views to avoid N+1.
      #
      # @param [Array<Notification>, ActiveRecord_AssociationRelation<Notification>, Mongoid::Criteria<Notification>] notifications Array or database query of the notifications to test member exists
      # @return [Boolean] If group member of the notifications exists
      def group_member_exists?(notifications)
        # :nocov:
        case ActivityNotification.config.orm
        when :dynamoid
          # Query the group owner index for each notification, since a condition with IN operator on group_owner_id scans the whole table
          notifications.to_a.any? { |notification| where(group_owner_id: notification.id).first.present? }
        else
          notifications.present? and group_members_of_owner_ids_only(notifications.map(&:id)).exists?
        end
        # :nocov:
      end

      # Sends batch notification email to the target.
      #
      # @param [Object]              target        Target of batch notification email
      # @param [Array<Notification>] notifications Target notifications to send batch notification email
      # @param [Hash]                options       Options for notification email
      # @option options [Boolean]        :send_later  (false)          If it sends notification email asynchronously
      # @option options [String, Symbol] :fallback    (:batch_default) Fallback template to use when MissingTemplate is raised
      # @option options [String]         :batch_key   (nil)            Key of the batch notification email, a key of the first notification will be used if not specified
      # @return [Mail::Message, ActionMailer::DeliveryJob|NilClass] Email message or its delivery job, return NilClass for wrong target
      def send_batch_notification_email(target, notifications, options = {})
        notifications.blank? and return
        batch_key = options[:batch_key] || notifications.first.key
        if target.batch_notification_email_allowed?(batch_key) &&
           target.subscribes_to_notification_email?(batch_key)
          send_later = options.has_key?(:send_later) ? options[:send_later] : true
          send_later ?
            @@notification_mailer.send_batch_notification_email(target, notifications, batch_key, options).deliver_later :
            @@notification_mailer.send_batch_notification_email(target, notifications, batch_key, options).deliver_now
        end
      end

      # Returns available options for kinds of notify methods.
      #
      # @return [Array<Notification>] Available options for kinds of notify methods
      # Returns optional target classes to broadcast updated notifications of events.
      # @api private
      # @return [Array<Class>] Optional target classes of Action Cable channels
      def action_cable_optional_target_classes
        # acts_as_notifiable loads only the optional targets that the notifiable models use
        require 'activity_notification/optional_targets/action_cable_channel'
        require 'activity_notification/optional_targets/action_cable_api_channel'
        [ActivityNotification::OptionalTarget::ActionCableChannel, ActivityNotification::OptionalTarget::ActionCableApiChannel]
      end

      def available_options
        [:key, :group, :group_expiry_delay, :notifier, :parameters, :send_email, :send_later, :pass_full_options, :event_key, :event_version, :update_existing].freeze
      end

      # Defines mailer class to send notification
      def set_notification_mailer
        @@notification_mailer = ActivityNotification.config.mailer.constantize
      end

      # Returns valid group owner within the expiration period
      #
      # @param [Object]                  target             Target to send notifications
      # @param [Object]                  notifiable         Notifiable instance
      # @param [String]                  key                Key of the notification
      # @param [Object]                  group              Group unit of the notifications
      # @param [ActiveSupport::Duration] group_expiry_delay Expiry period of a notification group
      # @return [Notification] Valid group owner within the expiration period
      def valid_group_owner(target, notifiable, key, group, group_expiry_delay)
        return nil if group.blank?
        # Bundle notification group by target, notifiable_type, group and key
        # Different notifiable.id can be made in a same group
        group_owner_notifications = filtered_by_target(target).filtered_by_type(notifiable.to_class_name).filtered_by_key(key)
                                   .filtered_by_group(group).group_owners_only.unopened_only
        group_expiry_delay.present? ?
          group_owner_notifications.within_expiration_only(group_expiry_delay).earliest :
          group_owner_notifications.earliest
      end

      # Stores notifications to datastore
      # @api private
      def store_notification(target, notifiable, key, options = {})
        target_type        = target.to_class_name
        event_key          = validate_event_options(options)
        parameters         = options[:parameters]         || {}
        parameters.merge!(options.except(*available_options))
        parameters.merge!(notifiable.notification_parameters(target_type, key))
        if event_key.present? && (existing_notification = find_event_notification(target, event_key))
          return existing_notification.store_event(parameters, options)
        end
        group              = options[:group]              || notifiable.notification_group(target_type, key)
        group_expiry_delay = options[:group_expiry_delay] || notifiable.notification_group_expiry_delay(target_type, key)
        notifier           = options[:notifier]           || notifiable.notifier(target_type, key)
        group_owner = valid_group_owner(target, notifiable, key, group, group_expiry_delay)

        notification = new({ target: target, notifiable: notifiable, key: key, group: group, parameters: parameters, notifier: notifier, group_owner: group_owner })
        if event_key.present?
          notification.event_key     = event_key
          notification.event_version = options[:event_version]
          begin
            notification.prepare_to_store.save_event_notification
          rescue => e
            raise unless event_key_conflict?(e)
            # Another process has stored the notification of the same event
            existing_notification = find_event_notification(target, event_key)
            raise if existing_notification.nil?
            return existing_notification.store_event(parameters, options)
          end
          notification.event_result = :created
        else
          notification.prepare_to_store.save
        end
        notification.after_store
        notification
      end

      # Validates the options for event keys.
      # @api private
      # @param [Hash] options Options for notifications
      # @return [String, nil] Event key, or nil when :event_key option is not given
      # @raise [ActivityNotification::ConfigError] When the columns for event keys do not exist
      # @raise [ArgumentError] When the options for event keys are invalid
      def validate_event_options(options)
        event_key = options[:event_key]
        if event_key.nil?
          raise ArgumentError, ":event_version and :update_existing options need :event_key option" if options[:update_existing] || !options[:event_version].nil?
          return nil
        end
        unless event_key_available?
          raise ActivityNotification::ConfigError,
            ":event_key option needs event_key and event_version columns in the notifications table. Run rails generate activity_notification:add_event_key_to_notifications and migrate the database."
        end
        raise ArgumentError, ":event_key option must be a String" unless event_key.is_a?(String)
        raise ArgumentError, ":event_key option must not be blank" if event_key.blank?
        raise ArgumentError, ":event_key option must be #{MAX_EVENT_KEY_LENGTH} characters or less" if event_key.length > MAX_EVENT_KEY_LENGTH
        unless options[:event_version].nil? || options[:event_version].is_a?(Integer)
          raise ArgumentError, ":event_version option must be an Integer"
        end
        raise ArgumentError, ":update_existing option needs :event_version option" if options[:update_existing] && options[:event_version].nil?
        event_key
      end

      # Checks if targets collection is empty without loading all records
      # @api private
      # @param [Object] targets Targets collection (can be an ActiveRecord::Relation, Mongoid::Criteria, Array, etc.)
      # @return [Boolean] True if targets is empty
      def targets_empty?(targets)
        # For ActiveRecord relations and Mongoid criteria, use exists? to avoid loading all records
        if targets.respond_to?(:exists?)
          !targets.exists?
        else
          # For arrays and other enumerables, use blank?
          targets.blank?
        end
      end

      # Merges instance subscription targets with the main targets list, deduplicating.
      # @api private
      #
      # @param [Object] targets Main targets collection (can be an ActiveRecord::Relation, Mongoid::Criteria, Array, etc.)
      # @param [Array] instance_targets Targets from instance-level subscriptions
      # @return [Array] Deduplicated array of all targets
      def merge_targets(targets, instance_targets)
        return targets if instance_targets.blank?
        all_targets = targets.respond_to?(:to_a) ? targets.to_a : Array(targets)
        (all_targets + instance_targets).uniq
      end

      # Processes targets in batches for memory efficiency with large collections
      # @api private
      # 
      # For ActiveRecord::Relation, uses find_each which loads records in batches (default 1000).
      # For Mongoid::Criteria, uses each which leverages MongoDB's cursor batching.
      # For Arrays and other enumerables, uses standard iteration.
      # 
      # Note: When called from async jobs (notify_all_later), ActiveRecord relations may be
      # serialized to arrays before reaching this method, which limits batch processing benefits.
      # Consider using notify_later with target_type instead of notify_all_later with relations
      # for large datasets in async scenarios.
      #
      # @param [Object] targets Targets collection (can be an ActiveRecord::Relation, Mongoid::Criteria, Array, etc.)
      # @param [Object] notifiable Notifiable instance
      # @param [Hash] options Options for notifications
      # @option options [Integer] :batch_size (1000) Batch size for ActiveRecord find_each (optional)
      # @return [Array<Notification>] Array of generated notifications
      def process_targets_in_batches(targets, notifiable, options = {})
        notifications = []
        
        # For ActiveRecord relations, use find_each to process in batches
        # This loads records in batches (default 1000) to avoid loading all records into memory
        if targets.respond_to?(:find_each)
          batch_options = {}
          batch_options[:batch_size] = options[:batch_size] if options[:batch_size]
          
          targets.find_each(**batch_options) do |target|
            notification = notify_to(target, notifiable, options)
            notifications << notification
          end
        else
          # For arrays and other enumerables, use standard map approach
          # Already in memory, so no batching benefit
          notifications = targets.map { |target| notify_to(target, notifiable, options) }
        end
        
        notifications
      end
    end

    # :nocov:
    # Returns prepared notification object to store
    # @return [Object] prepared notification object to store
    def prepare_to_store
      self
    end

    # Call after store action with stored notification
    def after_store
    end
    # :nocov:

    # Sends notification email to the target.
    #
    # @param [Hash] options Options for notification email
    # @option options [Boolean]        :send_later            If it sends notification email asynchronously
    # @option options [String, Symbol] :fallback   (:default) Fallback template to use when MissingTemplate is raised
    # @return [Mail::Message, ActionMailer::DeliveryJob, NilClass] Email message, its delivery job, or nil if notification not found
    def send_notification_email(options = {})
      if target.notification_email_allowed?(notifiable, key) &&
         notifiable.notification_email_allowed?(target, key) &&
         email_subscribed?
        send_later = options.has_key?(:send_later) ? options[:send_later] : true
        send_later ?
          @@notification_mailer.send_notification_email(self, options).deliver_later :
          @@notification_mailer.send_notification_email(self, options).deliver_now
      end
    end

    # Handles the notification stored for the same event again.
    # @api private
    # @param [Hash] parameters Parameters of the new event
    # @param [Hash] options Options for notifications
    # @return [Notification] This notification with {#event_result}
    def store_event(parameters, options = {})
      self.event_result = if options[:update_existing]
        update_event(parameters, options[:event_version]) ? :updated : :stale
      else
        :duplicated
      end
      self
    end

    # Returns if the event version is newer than the stored event version.
    # @api private
    # @param [Integer] event_version Event version to compare
    # @param [Integer, nil] stored_event_version Stored event version
    # @return [Boolean] If the event version is newer
    def newer_event_version?(event_version, stored_event_version = self.event_version)
      stored_event_version.nil? || event_version > stored_event_version
    end

    # Publishes notification to the optional targets.
    #
    # @param [Hash] options Options for optional targets
    # @param [Array<Class>] only (nil) Optional target classes to publish to, or nil for all optional targets
    # @return [Hash] Result of publishing to optional target
    def publish_to_optional_targets(options = {}, only: nil)
      optional_targets = notifiable.optional_targets(target.to_resources_name, key)
      optional_targets = optional_targets.select { |optional_target| only.any? { |optional_target_class| optional_target.is_a?(optional_target_class) } } unless only.nil?
      optional_targets.map { |optional_target|
        optional_target_name = optional_target.to_optional_target_name
        if optional_target_subscribed?(optional_target_name)
          begin
            optional_target.notify(self, options[optional_target_name] || {})
            [optional_target_name, true]
          rescue => e
            Rails.logger.error(e)
            if ActivityNotification.config.rescue_optional_target_errors
              [optional_target_name, e]
            else
              raise e
            end
          end
        else
          [optional_target_name, false]
        end
      }.to_h
    end

    # Opens the notification.
    #
    # @param [Hash] options Options for opening notifications
    # @option options [DateTime] :opened_at   (Time.current) Time to set to opened_at of the notification record
    # @option options [Boolean] :with_members (true)         If it opens notifications including group members
    # @option options [Boolean] :skip_validation (true)      If it skips validation of the notification record
    # @return [Integer] Number of opened notification records
    def open!(options = {})
      opened? and return 0
      opened_at    = options[:opened_at] || Time.current
      with_members = options.has_key?(:with_members) ? options[:with_members] : true
      unopened_member_count = with_members ? group_members.unopened_only.count : 0
      group_members.update_all(opened_at: opened_at) if with_members
      options[:skip_validation] ? update_attribute(:opened_at, opened_at) : update(opened_at: opened_at)
      unopened_member_count + 1
    end

    # Returns a token to open the notification by HTTP GET request to move action.
    # GET requests are not protected from CSRF, so move action opens the notification only with this token.
    # move_notification_path_for and move_notification_url_for helpers add this token when open: true is specified.
    #
    # @return [String] Token to open the notification by move action
    def open_token
      ActivityNotification.open_token_verifier.generate(id.to_s, purpose: :open_notification)
    end

    # Returns if the token is valid to open the notification by move action.
    #
    # @param [String] token Token to verify
    # @return [Boolean] If the token is valid to open the notification
    def valid_open_token?(token)
      token.is_a?(String) && ActivityNotification.open_token_verifier.verified(token, purpose: :open_notification) == id.to_s
    end

    # Returns if the notification is unopened.
    #
    # @return [Boolean] If the notification is unopened
    def unopened?
      !opened?
    end

    # Returns if the notification is opened.
    #
    # @return [Boolean] If the notification is opened
    def opened?
      opened_at.present?
    end

    # Returns if the notification is group owner.
    #
    # @return [Boolean] If the notification is group owner
    def group_owner?
      !group_member?
    end

    # Returns if the notification is group member belonging to owner.
    #
    # @return [Boolean] If the notification is group member
    def group_member?
      group_owner_id.present?
    end

    # Returns if group member of the notification exists.
    # This method is designed to cache group by query result to avoid N+1 call.
    #
    # @param [Integer] limit Limit to query for opened notifications
    # @return [Boolean] If group member of the notification exists
    def group_member_exists?(limit = ActivityNotification.config.opened_index_limit)
      group_member_count(limit) > 0
    end

    # Returns if group member notifier except group owner notifier exists.
    # It always returns false if group owner notifier is blank.
    # It counts only the member notifier of the same type with group owner notifier.
    # This method is designed to cache group by query result to avoid N+1 call.
    #
    # @param [Integer] limit Limit to query for opened notifications
    # @return [Boolean] If group member of the notification exists
    def group_member_notifier_exists?(limit = ActivityNotification.config.opened_index_limit)
      group_member_notifier_count(limit) > 0
    end

    # Returns count of group members of the notification.
    # This method is designed to cache group by query result to avoid N+1 call.
    #
    # @param [Integer] limit Limit to query for opened notifications
    # @return [Integer] Count of group members of the notification
    def group_member_count(limit = ActivityNotification.config.opened_index_limit)
      meta_group_member_count(:opened_group_member_count, :unopened_group_member_count, limit)
    end

    # Returns count of group notifications including owner and members.
    # This method is designed to cache group by query result to avoid N+1 call.
    #
    # @param [Integer] limit Limit to query for opened notifications
    # @return [Integer] Count of group notifications including owner and members
    def group_notification_count(limit = ActivityNotification.config.opened_index_limit)
      group_member_count(limit) + 1
    end

    # Returns count of group member notifiers of the notification not including group owner notifier.
    # It always returns 0 if group owner notifier is blank.
    # It counts only the member notifier of the same type with group owner notifier.
    # This method is designed to cache group by query result to avoid N+1 call.
    #
    # @param [Integer] limit Limit to query for opened notifications
    # @return [Integer] Count of group member notifiers of the notification
    def group_member_notifier_count(limit = ActivityNotification.config.opened_index_limit)
      meta_group_member_count(:opened_group_member_notifier_count, :unopened_group_member_notifier_count, limit)
    end

    # Returns count of group member notifiers including group owner notifier.
    # It always returns 0 if group owner notifier is blank.
    # This method is designed to cache group by query result to avoid N+1 call.
    #
    # @param [Integer] limit Limit to query for opened notifications
    # @return [Integer] Count of group notifications including owner and members
    def group_notifier_count(limit = ActivityNotification.config.opened_index_limit)
      notification = group_member? && group_owner.present? ? group_owner : self
      notification.notifier.present? ? group_member_notifier_count(limit) + 1 : 0
    end

    # Returns the latest group member notification instance of this notification.
    # If this group owner has no group members, group owner instance self will be returned.
    #
    # @return [Notification] Notification instance of the latest group member notification
    def latest_group_member
      notification = group_member? && group_owner.present? ? group_owner : self
      notification.group_member_exists? ? notification.group_members.latest : self
    end

    # Remove from notification group and make a new group owner.
    #
    # @return [Notification] New group owner instance of the notification group
    def remove_from_group
      new_group_owner = group_members.earliest
      if new_group_owner.present?
        new_group_owner.update(group_owner_id: nil)
        group_members.update_all(group_owner_id: new_group_owner.id)
      end
      new_group_owner
    end

    # Returns notifiable_path to move after opening notification with notifiable.notifiable_path.
    #
    # @return [String] Notifiable path URL to move after opening notification
    def notifiable_path
      notifiable.blank? and raise ActivityNotification::NotifiableNotFoundError.new("Couldn't find associated notifiable (#{notifiable_type}) of #{self.class.name} with 'id'=#{id}")
      notifiable.notifiable_path(target_type, key)
    end

    # Returns printable notifiable model name to show in view or email.
    # @return [String] Printable notifiable model name
    def printable_notifiable_name
      notifiable.printable_notifiable_name(target, key)
    end

    # Returns if the target subscribes this notification.
    # @return [Boolean] If the target subscribes the notification
    def subscribed?
      target.subscribes_to_notification?(key)
    end

    # Returns if the target subscribes this notification email.
    # @return [Boolean] If the target subscribes the notification
    def email_subscribed?
      target.subscribes_to_notification_email?(key)
    end

    # Returns if the target subscribes this notification email.
    # @param [String, Symbol] optional_target_name Class name of the optional target implementation (e.g. :amazon_sns, :slack)
    # @return [Boolean] If the target subscribes the specified optional target of the notification
    def optional_target_subscribed?(optional_target_name)
      target.subscribes_to_optional_target?(key, optional_target_name)
    end

    # Returns optional_targets of the notification from configured field or overridden method.
    # @return [Array<ActivityNotification::OptionalTarget::Base>] Array of optional target instances
    def optional_targets
      notifiable.optional_targets(target.to_resources_name, key)
    end

    # Returns optional_target names of the notification from configured field or overridden method.
    # @return [Array<Symbol>] Array of optional target names
    def optional_target_names
      notifiable.optional_target_names(target.to_resources_name, key)
    end

    protected

      # Returns count of various members of the notification.
      # This method is designed to cache group by query result to avoid N+1 call.
      # @api protected
      #
      # @param [Symbol] opened_member_count_method_name Method name to count members of unopened index
      # @param [Symbol] unopened_member_count_method_name Method name to count members of opened index
      # @param [Integer] limit Limit to query for opened notifications
      # @return [Integer] Count of various members of the notification
      def meta_group_member_count(opened_member_count_method_name, unopened_member_count_method_name, limit)
        notification = group_member? && group_owner.present? ? group_owner : self
        notification.opened? ?
          notification.send(opened_member_count_method_name, limit) :
          notification.send(unopened_member_count_method_name)
      end

  end
end