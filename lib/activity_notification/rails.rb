require 'activity_notification/rails/routes'

module ActivityNotification #:nodoc:
  class Engine < ::Rails::Engine #:nodoc:
    require 'jquery-rails'

    # Register the deprecator so that config.active_support.deprecation settings of the application apply to it
    initializer "activity_notification.deprecator" do |app|
      app.deprecators[:activity_notification] = ActivityNotification.deprecator if app.respond_to?(:deprecators)
    end
  end
end
