module ActivityNotification
  # Controller to manage notifications API.
  class NotificationsApiController < NotificationsController
    # Include Swagger API reference
    include Swagger::NotificationsApi
    # Include CommonApiController to select target and define common methods
    include CommonApiController
    rescue_from ActivityNotification::NotifiableNotFoundError, with: :render_notifiable_not_found

    # Returns notification index of the target.
    #
    # GET /:target_type/:target_id/notifications
    # @overload index(params)
    #   @param [Hash] params Request parameter options for notification index
    #   @option params [String] :filter                 (nil)     Filter option to load notification index by their status (Nothing as auto, 'opened' or 'unopened')
    #   @option params [String] :limit                  (nil)     Maximum number of notifications to return
    #   @option params [String] :reverse                ('false') Whether notification index will be ordered as earliest first
    #   @option params [String] :without_grouping       ('false') Whether notification index will include group members
    #   @option params [String] :with_group_members     ('false') Whether notification index will include group members
    #   @option params [String] :filtered_by_type       (nil)     Notifiable type to filter notification index
    #   @option params [String] :filtered_by_group_type (nil)     Group type to filter notification index, valid with :filtered_by_group_id
    #   @option params [String] :filtered_by_group_id   (nil)     Group instance ID to filter notification index, valid with :filtered_by_group_type
    #   @option params [String] :filtered_by_key        (nil)     Key of notifications to filter notification index
    #   @option params [String] :later_than             (nil)     ISO 8601 format time to filter notification index later than specified time
    #   @option params [String] :earlier_than           (nil)     ISO 8601 format time to filter notification index earlier than specified time
    #   @return [JSON] count: number of notification index records, notifications: notification index
    def index
      super
      render json: {
        count: @notifications.size, 
        notifications: notifications_json(@notifications)
      }
    end

    # Opens all notifications of the target.
    #
    # POST /:target_type/:target_id/notifications/open_all
    # @overload open_all(params)
    #   @param [Hash] params Request parameters
    #   @option params [String] :filtered_by_type       (nil)     Notifiable type to filter notification index
    #   @option params [String] :filtered_by_group_type (nil)     Group type to filter notification index, valid with :filtered_by_group_id
    #   @option params [String] :filtered_by_group_id   (nil)     Group instance ID to filter notification index, valid with :filtered_by_group_type
    #   @option params [String] :filtered_by_key        (nil)     Key of notifications to filter notification index
    #   @option params [String] :later_than             (nil)     ISO 8601 format time to filter notification index later than specified time
    #   @option params [String] :earlier_than           (nil)     ISO 8601 format time to filter notification index earlier than specified time
    #   @option params [Array]  :ids                    (nil)     Array of specific notification IDs to open
    #   @return [JSON] count: number of opened notification records, notifications: opened notifications
    def open_all
      super
      render json: {
        count: @opened_notifications.size,
        notifications: notifications_json(@opened_notifications)
      }
    end

    # Destroys all notifications of the target matching filter criteria.
    #
    # POST /:target_type/:target_id/notifications/destroy_all
    # @overload destroy_all(params)
    #   @param [Hash] params Request parameters
    #   @option params [String] :filtered_by_type       (nil) Notifiable type to filter notifications
    #   @option params [String] :filtered_by_group_type (nil) Group type to filter notifications, valid with :filtered_by_group_id
    #   @option params [String] :filtered_by_group_id   (nil) Group instance ID to filter notifications, valid with :filtered_by_group_type
    #   @option params [String] :filtered_by_key        (nil) Key of notifications to filter
    #   @option params [String] :later_than             (nil) ISO 8601 format time to filter notifications later than specified time
    #   @option params [String] :earlier_than           (nil) ISO 8601 format time to filter notifications earlier than specified time
    #   @option params [Array]  :ids                    (nil) Array of specific notification IDs to destroy
    #   @return [JSON] count: number of destroyed notification records, notifications: destroyed notifications
    def destroy_all
      super
      render json: {
        count: @destroyed_notifications.size,
        notifications: notifications_json(@destroyed_notifications)
      }
    end
  
    # Returns a single notification.
    #
    # GET /:target_type/:target_id/notifications/:id
    # @overload show(params)
    #   @param [Hash] params Request parameters
    #   @return [JSON] Found single notification
    def show
      super
      render json: notification_json
    end
  
    # Deletes a notification.
    #
    # DELETE /:target_type/:target_id/notifications/:id
    # @overload destroy(params)
    #   @param [Hash] params Request parameters
    #   @return [JSON] 204 No Content
    def destroy
      super
      head 204
    end
  
    # Opens a notification.
    #
    # PUT /:target_type/:target_id/notifications/:id/open
    # @overload open(params)
    #   @param [Hash] params Request parameters
    #   @option params [String] :move ('false') Whether it redirects to notifiable_path after the notification is opened
    #   @return [JSON] count: number of opened notification records, notification: opened notification
    def open
      super
      unless params[:move].to_s.to_boolean(false)
        render json: {
          count: @opened_notifications_count,
          notification: notification_json
        }
      end
    end

    # Moves to notifiable_path of the notification.
    #
    # GET /:target_type/:target_id/notifications/:id/move
    # @overload open(params)
    #   @param [Hash] params Request parameters
    #   @option params [String] :open ('false') Whether the notification will be opened
    #   @return [JSON] location: notifiable path, count: number of opened notification records, notification: specified notification
    def move
      super
      render status: 302, location: @notification.notifiable_path, json: {
        location: @notification.notifiable_path,
        count: (@opened_notifications_count || 0),
        notification: notification_json
      }
    end

    protected

      # Returns options for notification JSON
      # @api protected
      def notification_json_options
        include_options =
          if ActivityNotification.config.restrict_api_response_fields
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
        {
          include: include_options,
          methods: [:notifiable_path, :printable_notifiable_name, :group_member_notifier_count, :group_notification_count] + polymorphic_association_json_methods(ActivityNotification::Notification)
        }
      end

      # Returns JSON of notifications in index responses.
      # A notification whose notifiable was deleted has null notifiable_path and printable_notifiable_name
      # so that one orphaned notification does not make the whole response fail.
      # @api protected
      # @param [Array<Notification>] notifications Notifications to render
      # @return [Array<Hash>] JSON of the notifications
      def notifications_json(notifications)
        notifications.map do |notification|
          if notification.notifiable.present?
            notification.as_json(notification_json_options)
          else
            json_options = notification_json_options
            json_options[:methods] -= [:notifiable_path, :printable_notifiable_name]
            notification.as_json(json_options).merge('notifiable_path' => nil, 'printable_notifiable_name' => nil)
          end
        end
      end

      # Returns JSON of @notification
      # @api protected
      def notification_json
        @notification.as_json(notification_json_options)
      end

      # Render associated notifiable record not found error with 500 status
      # @api protected
      # @param [Error] error Error object
      # @return [void]
      def render_notifiable_not_found(error)
        render status: 500, json: error_response(code: 500, message: "Associated record not found", type: error.message)
      end

  end
end