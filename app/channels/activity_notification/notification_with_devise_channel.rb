# Action Cable channel to subscribe broadcasted notifications with Devise authentication.
class ActivityNotification::NotificationWithDeviseChannel < ActivityNotification::NotificationChannel
  if defined?(ActionCable)
    # Include PolymorphicHelpers to resolve string extentions
    include ActivityNotification::PolymorphicHelpers

    protected

      # Find current signed-in target from Devise session data.
      # @api protected
      # @param [String] devise_type Class name of authenticated Devise resource
      # @return [Object] Current signed-in target
      def find_current_target(devise_type = nil)
        devise_type = (devise_type || @target.notification_devise_resource.class.name).to_s
        key, salt = session["warden.user.#{devise_type.to_resource_name}.key"]
        # Check the authenticatable salt and the activity of the resource as Devise does for each request,
        # so that sessions invalidated by password changes or inactive resources are rejected
        current_resource = devise_type.to_model_class.serialize_from_session(key, salt)
        current_resource&.active_for_authentication? ? current_resource : nil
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
