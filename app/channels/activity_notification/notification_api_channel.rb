# Action Cable API channel to subscribe broadcasted notifications.
class ActivityNotification::NotificationApiChannel < ActivityNotification::NotificationChannel
  if defined?(ActionCable)
  # ActionCable::Channel::Base#subscribed
  # @see https://api.rubyonrails.org/classes/ActionCable/Channel/Base.html#method-i-subscribed
    def subscribed
      # before_subscribe callbacks do not halt the chain on reject
      return if subscription_rejected?
      stream_from "#{ActivityNotification.config.notification_api_channel_prefix}_#{@target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{@target.id}"
    rescue
      reject
    end
    # Keep subscribed private as ActionCable::Channel::Base does, so that clients cannot call it as an action
    private :subscribed
  end
end
