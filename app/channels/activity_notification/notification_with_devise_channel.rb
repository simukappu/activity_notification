# Action Cable channel to subscribe broadcasted notifications with Devise authentication.
class ActivityNotification::NotificationWithDeviseChannel < ActivityNotification::NotificationChannel
  if defined?(ActionCable)
    # Include PolymorphicHelpers to resolve string extentions
    include ActivityNotification::PolymorphicHelpers
    after_subscribe :start_reauthentication_timer

    protected

      # Find current signed-in target from Devise session data.
      # @api protected
      # @param [String] devise_type Class name of authenticated Devise resource
      # @param [Boolean] reauthentication Whether it authenticates the subscriber again after subscribing.
      #   The inactivity timeout is not checked then, since the session cookie of the connection is not updated by later requests.
      # @return [Object] Current signed-in target
      def find_current_target(devise_type = nil, reauthentication: false)
        devise_type = (devise_type || @target.notification_devise_resource.class.name).to_s
        devise_class = devise_type.to_model_class
        # Do not call the lookup on classes that are not Devise models
        return nil unless devise_class.respond_to?(:serialize_from_session) && devise_class.respond_to?(:devise_modules)
        scope = devise_type.to_resource_name
        key, salt = session["warden.user.#{scope}.key"]
        # Check the authenticatable salt and the activity of the resource as Devise does for each request,
        # so that sessions invalidated by password changes or inactive resources are rejected
        current_resource = devise_class.serialize_from_session(key, salt)
        return nil unless current_resource&.active_for_authentication?
        # Check the inactivity timeout of Devise :timeoutable module with the last request time in the session
        return nil if !reauthentication && current_resource.respond_to?(:timedout?) && current_resource.timedout?(last_request_at(scope))
        current_resource
      end

      # Returns the last request time stored in the session by Devise :timeoutable module.
      # @api protected
      # @param [String] scope Devise scope of the resource
      # @return [Time, nil] Last request time
      def last_request_at(scope)
        last_request_at = (session["warden.user.#{scope}.session"] || {})["last_request_at"]
        case last_request_at
        when Integer then Time.at(last_request_at).utc
        when String  then Time.parse(last_request_at)
        end
      end

      # Get current session from cookies.
      # @api protected
      # @return [Hash] Session from cookies
      def session
        @session ||= connection.__send__(:cookies).encrypted[Rails.application.config.session_options[:key]]
      end

      # Sets @target instance variable from request parameters.
      # This method override super (ActivityNotification::NotificationChannel#set_target)
      # to set devise authenticated target when the target_id params is not specified.
      # @api protected
      # @return [Object] Target instance (Reject subscription when request parameters are not enough)
      def set_target
        reject and return if (target_type = params[:target_type]).blank?
        if params[:target_id].blank? && params["#{target_type.to_s.to_resource_name.rpartition('/').last}_id"].blank?
          reject and return if params[:devise_type].blank?
          current_target = find_current_target(params[:devise_type])
          params[:target_id] = target_type.to_model_class.resolve_current_devise_target(current_target)
          reject and return if params[:target_id].blank?
        end
        super
      rescue
        # Reject when the session has no signed-in resource
        reject
      end

      # Authenticate the target of requested notification with authenticated devise resource.
      # @api protected
      # @return [Response] Returns connected or rejected
      def authenticate_target!
        current_resource = find_current_target
        reject unless @target.authenticated_with_devise?(current_resource)
      rescue
        reject
      end
  end
end
