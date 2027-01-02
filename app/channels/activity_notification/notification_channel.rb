if defined?(ActionCable)
  # Action Cable channel to subscribe broadcasted notifications.
  class ActivityNotification::NotificationChannel < ActivityNotification.config.parent_channel.constantize
    before_subscribe :set_target
    before_subscribe :authenticate_target!

    # ActionCable::Channel::Base#subscribed
    # @see https://api.rubyonrails.org/classes/ActionCable/Channel/Base.html#method-i-subscribed
    def subscribed
      # before_subscribe callbacks do not halt the chain on reject
      return if subscription_rejected?
      stream_from "#{ActivityNotification.config.notification_channel_prefix}_#{@target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{@target.id}"
    rescue
      reject
    end
    # Keep subscribed private as ActionCable::Channel::Base does, so that clients cannot call it as an action
    private :subscribed

    protected

      # Sets @target instance variable from request parameters.
      # When the subscription has no target_id parameters, it sets the signed-in target found by config.current_target_for_subscription.
      # @api protected
      # @return [Object] Target instance (Reject subscription when request parameters are not enough)
      def set_target
        target_type = params[:target_type]
        target_class = target_type.to_s.to_model_class
        # Do not query models that are not configured as targets
        reject and return unless target_class.respond_to?(:available_as_target?) && target_class.available_as_target?
        target_id = params[:target_id].presence || params["#{target_type.to_s.to_resource_name.rpartition('/').last}_id"].presence
        @target = target_id.nil? ? find_current_target_for_subscription(target_class) : target_class.find_by!(id: target_id)
        reject and return if @target.nil?
        # Reject subscriptions for targets that do not allow Action Cable broadcasting, since nothing is broadcasted to them
        reject and return unless @target.notification_action_cable_allowed?
        rescue
        reject
      end

      # Finds the signed-in target with config.current_target_for_subscription.
      # @api protected
      # @param [Class] target_class Target class of the subscription
      # @return [Object, nil] Signed-in target, or nil when it is not configured or not found
      def find_current_target_for_subscription(target_class)
        resolver = ActivityNotification.config.current_target_for_subscription
        current_target = resolver.call(self, target_class) if resolver.present?
        current_target if current_target.is_a?(target_class)
      end

      # Allow the target to subscribe notification channel if notification_action_cable_with_devise? returns false
      # @api protected
      # @return [Response] Returns connected or rejected
      def authenticate_target!
        reject and return if @target.nil? || @target.notification_action_cable_with_devise?
        authorize_target_subscription!
      end

      # Starts a periodic timer to authenticate the subscriber again with config.action_cable_reauthentication_interval.
      # Called from the channels with Devise integration after subscribing.
      # @api protected
      # @return [void]
      def start_reauthentication_timer
        interval = ActivityNotification.config.action_cable_reauthentication_interval
        # Connection stubs of ActionCable::Channel::TestCase have no server in Rails 7.0
        return if interval.nil? || subscription_rejected? || @target.nil? || !connection.respond_to?(:server)
        active_periodic_timers << start_periodic_timer(-> { reauthenticate_target! }, every: interval)
      end

      # Stops streaming when the subscriber is no longer authenticated as the target.
      # @api protected
      # @return [void]
      def reauthenticate_target!
        authenticated = begin
          @target.authenticated_with_devise?(find_current_target(nil, reauthentication: true))
        rescue
          false
        end
        stop_all_streams unless authenticated
      end

      # Authorize the subscription to the target with config.authorize_target_subscription
      # @api protected
      # @return [Response] Returns rejected when config.authorize_target_subscription is not configured or returns false
      def authorize_target_subscription!
        authorizer = ActivityNotification.config.authorize_target_subscription
        reject if authorizer.nil? || !authorizer.call(self, @target)
      rescue
        reject
      end
  end
else
  # :nocov:
  class ActivityNotification::NotificationChannel; end
  # :nocov:
end
