# Action Cable channel to subscribe broadcasted notifications with Devise authentication.
class ActivityNotification::NotificationWithDeviseChannel < ActivityNotification::NotificationChannel
  if defined?(ActionCable)
    # Include PolymorphicHelpers to resolve string extentions
    include ActivityNotification::PolymorphicHelpers
    after_subscribe :start_reauthentication_timer

    protected

      # Find current signed-in target with Warden of the connection, as current_user of Devise does for each request.
      # Warden runs its callbacks, so that Devise and its extensions, such as :timeoutable and :activatable,
      # two-factor authentication and session limits, reject the session in the same way as HTTP requests.
      # @api protected
      # @param [String] devise_type Class name of authenticated Devise resource
      # @param [Boolean] reauthentication Whether it authenticates the subscriber again after subscribing.
      #   The session is then loaded again without the callbacks, since the session of the connection is not updated by later requests.
      #   The salt and the activity of the resource are still checked.
      # @return [Object] Current signed-in target
      def find_current_target(devise_type = nil, reauthentication: false)
        devise_type = (devise_type || @target.notification_devise_resource.class.name).to_s
        devise_class = devise_type.to_model_class
        # Do not authenticate scopes of classes that are not Devise models
        return nil unless devise_class.respond_to?(:serialize_from_session) && devise_class.respond_to?(:devise_modules)
        return nil if (warden = self.warden).nil?
        scope = devise_type.to_resource_name.to_sym
        current_resource = catch(:warden) do
          reauthentication ? warden.session_serializer.fetch(scope) : warden.authenticate(scope: scope)
        end
        return nil unless current_resource.is_a?(devise_class) && current_resource.active_for_authentication?
        current_resource
      end

      # Returns Warden of the connection.
      # Warden is available when the Action Cable server is mounted in the Rails application with Warden middleware.
      # @api protected
      # @return [Warden::Proxy, nil] Warden of the connection
      def warden
        warden = connection.env['warden'] if connection.respond_to?(:env)
        logger.warn("#{self.class.name} rejects subscriptions, since Warden is not available on the Action Cable connection") if warden.nil?
        warden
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
