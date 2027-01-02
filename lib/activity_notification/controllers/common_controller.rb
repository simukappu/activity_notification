module ActivityNotification
  # Module included in controllers to select target
  module CommonController
    extend ActiveSupport::Concern

    included do
      # Include StoreController to allow ActivityNotification access to controller instance
      include StoreController
      # Include PolymorphicHelpers to resolve string extentions
      include PolymorphicHelpers

      # Set the target after the callbacks of config.parent_controller, so that authentication of the application runs first
      before_action :set_target
      before_action :authorize_target_request!
      before_action :set_view_prefixes
      rescue_from ActivityNotification::RecordInvalidError, with: ->(e){ render_unprocessable_entity(e.message) }
    end

    DEFAULT_VIEW_DIRECTORY = "default"

    # Returns view prefixes including the target view path for this request.
    # This method overrides ActionView::ViewPaths#_prefixes, which returns the prefixes shared by the controller class.
    # @api private
    # @return [Array<String>] View prefixes
    def _prefixes
      @_target_view_prefixes || super
    end

    protected

      # Sets @target instance variable from request parameters.
      # When the request has no target_id parameters, it sets the signed-in target found by config.current_target_for_request.
      # @api protected
      # @raise [ActivityNotification::ConfigError] When a route with the :with_devise option reaches a controller without Devise authentication
      # @return [Object] Target instance (Returns HTTP 400 when request parameters are invalid)
      def set_target
        reject_devise_route_without_devise_authentication
        if (target_type = params[:target_type]).present?
          target_class = target_type.to_model_class
          target_id = params[:target_id].presence || params["#{target_type.to_resource_name.rpartition('/').last}_id"].presence
          if target_id.nil? && (resolver = ActivityNotification.config.current_target_for_request).present?
            @target = resolver.call(self, target_class)
            unless @target.is_a?(target_class)
              @target = nil
              render status: 403, json: error_response(code: 403, message: "Unauthenticated as default target")
            end
          else
            @target = target_class.find_by!(id: target_id)
          end
        else
          render status: 400, json: error_response(code: 400, message: "Invalid parameter", type: "Parameter is missing or the value is empty: target_type")
        end
      end

      # Rejects a route configured with the :with_devise option that reaches a controller without Devise authentication.
      # The :with_devise routing option adds devise_type to the route defaults and selects a *_with_devise controller,
      # but an explicit :controller option, or the :controller key of the :with_subscription option, replaces that controller.
      # Without this check such a route would serve any target without authenticating the request.
      # @api protected
      # @raise [ActivityNotification::ConfigError] When the route has devise_type but this controller does not include DeviseAuthenticationController
      # @return [void]
      def reject_devise_route_without_devise_authentication
        return if request.path_parameters[:devise_type].blank? || is_a?(ActivityNotification::DeviseAuthenticationController)
        raise ActivityNotification::ConfigError,
          "#{self.class.name} is routed with the :with_devise option, but it does not include ActivityNotification::DeviseAuthenticationController. " \
          "Route to a controller that inherits from an activity_notification *_with_devise controller, or remove the :with_devise option."
      end

      # Authorizes the request to the target with config.authorize_target_request in the controllers without Devise integration.
      # The controllers with Devise integration authenticate the target with DeviseAuthenticationController#authenticate_target! instead.
      # @api protected
      # @return [Response] Returns HTTP 403 when config.authorize_target_request is not configured or returns false
      def authorize_target_request!
        return if is_a?(ActivityNotification::DeviseAuthenticationController)
        authorizer = ActivityNotification.config.authorize_target_request
        if authorizer.nil?
          render status: 403, json: error_response(code: 403, message: "Unauthorized target", type: "config.authorize_target_request is not configured")
        elsif !authorizer.call(self, @target)
          render status: 403, json: error_response(code: 403, message: "Unauthorized target")
        end
      end

      # Validate target with belonging model (e.g. Notification and Subscription)
      # @api protected
      # @param [Object] belonging_model belonging model (e.g. Notification and Subscription)
      # @return Nil or render HTTP 403 status
      def validate_target(belonging_model)
        if @target.present? && belonging_model.target != @target
          render status: 403, json: error_response(code: 403, message: "Forbidden because of invalid parameter", type: "Wrong target is specified")
        end
      end

      # Sets options to load resource index from request parameters.
      # This method is to be overridden.
      # @api protected
      # @return [Hash] options to load resource index
      def set_index_options
        raise NotImplementedError, "You have to implement #{self.class}##{__method__}"
      end

      # Loads resource index with request parameters.
      # This method is to be overridden.
      # @api protected
      # @return [Array] Array of resource index
      def load_index
        raise NotImplementedError, "You have to implement #{self.class}##{__method__}"
      end

      # Returns controller path.
      # This method is called from target_view_path method and can be overridden.
      # @api protected
      # @return [String] "activity_notification" as controller path
      def controller_path
        raise NotImplementedError, "You have to implement #{self.class}##{__method__}"
      end

      # Returns path of the target view templates.
      # Do not make this method public unless Renderable module calls controller's target_view_path method to render resources.
      # @api protected
      def target_view_path
        target_type = @target.to_resources_name
        view_path = [controller_path, target_type].join('/')
        lookup_context.exists?(action_name, view_path) ? view_path : [controller_path, DEFAULT_VIEW_DIRECTORY].join('/')
      end

      # Sets view prefixes for target view path.
      # Builds a new array for this request since the prefixes of the controller class are shared by all requests.
      # @api protected
      def set_view_prefixes
        @_target_view_prefixes = [target_view_path] + self.class._prefixes
        lookup_context.prefixes = @_target_view_prefixes
      end

      # Returns error response as Hash
      # @api protected
      # @return [Hash] Error message
      def error_response(error_info = {})
        { gem: "activity_notification", error: error_info }
      end

      # Render Resource Not Found error with 404 status
      # @api protected
      # @return [void]
      def render_resource_not_found(error = nil)
        message_type = error.respond_to?(:message) ? error.message : error
        render status: 404, json: error_response(code: 404, message: "Resource not found", type: message_type)
      end

      # Render Invalid Parameter error with 400 status
      # @api protected
      # @return [void]
      def render_invalid_parameter(message)
        render status: 400, json: error_response(code: 400, message: "Invalid parameter", type: message)
      end

      # Returns limit for index actions from request parameter, capped by ActivityNotification.config.max_index_limit.
      # @api protected
      # @return [Integer, nil] Limit for index actions
      def index_limit
        limit     = params[:limit].to_i > 0 ? params[:limit].to_i : nil
        max_limit = ActivityNotification.config.max_index_limit
        max_limit ? [limit || max_limit, max_limit].min : limit
      end

      # Validate param and return HTTP 400 unless it presents.
      # @api protected
      # @param [String, Symbol] param_name Parameter name to validate
      # @return [void]
      def validate_param(param_name)
        render_invalid_parameter("Parameter is missing: #{param_name}") if params[param_name].blank?
      end

      # Render Invalid Parameter error with 400 status
      # @api protected
      # @return [void]
      def render_unprocessable_entity(message)
        render status: 422, json: error_response(code: 422, message: "Unprocessable entity", type: message)
      end

      # Returns JavaScript view for ajax request or redirects to back as default.
      # @api protected
      # @return [Response] JavaScript view for ajax request or redirects to back as default
      def return_back_or_ajax
        set_index_options
        respond_to do |format|
          if request.xhr?
            load_index if params[:reload].to_s.to_boolean(true)
            format.js
          else
            redirect_back(fallback_location: { action: :index }, **@index_options) and return
          end
        end
      end
  end
end
