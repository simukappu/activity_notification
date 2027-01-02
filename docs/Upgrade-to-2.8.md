# Upgrade Guide: v2.7.x → v2.8.0

v2.8.0 makes the default configuration secure. This guide lists the breaking changes that need action, and then the new features that you configure only when you use them.

Upgrade to the latest v2.7.x first, and fix the deprecation warnings that it shows. Most of the changes below were shown as deprecation warnings in v2.7.6.

## Breaking changes

### Controllers and channels without Devise integration

The controllers and Action Cable channels without Devise integration (*NotificationsController*, *SubscriptionsController*, their API controllers, *NotificationChannel* and *NotificationApiChannel*) do not check that the requester is the target. They now reject every request and subscription unless *config.authorize_target_request* and *config.authorize_target_subscription* are configured. The controllers return HTTP 403 with "config.authorize_target_request is not configured" in the error type.

Configure them in your initializer, or use the *:with_devise* routing option and *action_cable_with_devise* option:

```ruby
config.authorize_target_request = ->(controller, target) { controller.current_user == target }
config.authorize_target_subscription = ->(channel, target) { channel.connection.current_user == target }
```

If your application already authorizes them in another way, such as in *config.parent_controller*, configure the options to return true explicitly to keep the behavior of v2.7.x, e.g. *config.authorize_target_request = ->(controller, target) { true }*.

See [Authorizing requests without Devise](Functions.md#authorizing-requests-without-devise) and [Subscribing notifications from channels](Functions.md#subscribing-notifications-from-channels).

### Order of setting the target in controllers

The controllers set the target from request parameters after the callbacks of *config.parent_controller*, so that your authentication runs first. Callbacks in your parent controller can no longer read *@target*. Move authorization of the target in such callbacks to *config.authorize_target_request*, which runs after the target is set.

The controllers with Devise integration still authenticate the Devise resource and the target before the callbacks of *config.parent_controller*.

### Action Cable channels for targets without broadcasting

The Action Cable channels reject subscriptions for targets that do not allow Action Cable broadcasting with *config.action_cable_enabled*, *config.action_cable_api_enabled* or *action_cable_allowed* option of *acts_as_target*, since nothing is broadcasted to them. The channels check the setting of the class of the loaded target record.

### Default of config.restrict_api_response_fields

*config.restrict_api_response_fields* defaults to true. The REST API and the Action Cable API channel embed associated records with only their id and printable_* method values. Set it false to embed all columns of associated records as in v2.7.x.

### Default of config.api_group_members_limit

*config.api_group_members_limit* defaults to 10. The REST API and the Action Cable API channel embed the latest 10 group members in each notification. Set nil to embed all group members as in v2.7.x.

### Default of config.action_cable_reauthentication_interval

*config.action_cable_reauthentication_interval* defaults to 300. The Action Cable channels with Devise integration check the session or the token of subscribers every 300 seconds, and stop streaming to subscribers who signed out or whose token expired.

If you use *change_headers_on_each_request* option of Devise Token Auth, make your client subscribe again with the new token, or set nil to check the token only when subscribing as in v2.7.x.

### Action Cable channels with Devise integration

*NotificationWithDeviseChannel* authenticates subscribers with Warden of the Action Cable connection, as *current_user* of Devise does for each request, instead of decoding the session cookie. It now works with any session store, such as Active Record or cache store, and the callbacks of Warden, Devise and its extensions, such as *:timeoutable*, two-factor authentication and session limits, also apply to the subscriptions.

Warden is available on the connection when the Action Cable server is mounted in your Rails application, as Rails does by default. If you run a standalone Action Cable server, the channel rejects every subscription, since the server does not run Warden middleware. Identify users in your *ApplicationCable::Connection* and use *NotificationChannel* with *config.authorize_target_subscription* instead. See [Subscribing notifications from channels](Functions.md#subscribing-notifications-from-channels).

### Routing option devise_default_routes without Devise integration

*notify_to* and *subscribed_by* with *devise_default_routes: true* and without *:with_devise* option create routes without *target_id*, such as */notifications*, as the new *:default_routes* option does. The option was ignored without *:with_devise* option in v2.7.x. Remove it if you want the routes with *target_id*.

### Instance-level subscriptions from the subscription controllers

*Notifiable#instance_subscription_allowed?* returns false by default, so the subscription controllers reject instance-level subscriptions with HTTP 422. Define it in your notifiable models that accept instance-level subscriptions:

```ruby
class Article < ActiveRecord::Base
  acts_as_notifiable :users, targets: ->(article, key) { article.project.members }

  def instance_subscription_allowed?(target, key = nil)
    project.members.include?(target)
  end
end
```

Instance-level subscriptions created with *create_subscription* of targets in your application code are not affected. See [Instance-level subscriptions](Functions.md#instance-level-subscriptions).

### Runtime dependencies

*railties* is the only runtime dependency. *jquery-rails*, *swagger-blocks* and *i18n* are removed.

* The bundled views no longer use jQuery. Their links with *remote: true* and *method: :put* and their JavaScript responses still need Rails UJS. Load *rails-ujs* of Action View, e.g. `//= require rails-ujs` in *application.js*, or keep `//= require jquery_ujs` and add *jquery-rails* to your Gemfile. If your application uses jQuery through *activity_notification*, add *jquery-rails* to your Gemfile.
* The OpenAPI document of the REST API is shipped as *lib/activity_notification/openapi.json*, which *ActivityNotification::ApidocsController* serves. The *ActivityNotification::Swagger* modules are removed. If your application extends the API reference with *swagger-blocks*, add *swagger-blocks* to your Gemfile and merge your definitions into the shipped document.

### Configuration errors

The following settings raise *ActivityNotification::ConfigError*:

* *config.enabled = false*. The option has no effect. Remove it from your initializer.
* *config.composite_key_delimiter* that can occur in class names, such as ':', with Dynamoid ORM. Use a delimiter such as '#' (default). Stored keys with such a delimiter need to be rewritten.

## New features

You configure these features only when you use them.

### Authentication without Devise

The controllers and channels without Devise integration work with other authentication, such as the [authentication generator of Rails](https://guides.rubyonrails.org/security.html#authentication). *config.current_target_for_request*, *config.current_target_for_subscription* and *:default_routes* routing option use the signed-in target as the default target, like */notifications* instead of */users/1/notifications*:

```ruby
# config/initializers/activity_notification.rb
config.authorize_target_request        = ->(controller, target) { Current.user.present? && Current.user == target }
config.current_target_for_request      = ->(controller, target_class) { Current.user }
config.authorize_target_subscription   = ->(channel, target) { channel.connection.current_user == target }
config.current_target_for_subscription = ->(channel, target_class) { channel.connection.current_user }
```

```ruby
# config/routes.rb
notify_to :users, default_routes: true, with_subscription: true
```

See [Authorizing requests without Devise](Functions.md#authorizing-requests-without-devise) and [Subscribing notifications from channels](Functions.md#subscribing-notifications-from-channels).

### Stop conditions of cascading notifications

*cascade_notify* accepts *stop_if* option, a method name of the notifiable, to stop the cascade when the method returns a truthy value, and *stop_on_open: false* to continue the cascade after the notification is opened. The cascade still stops when the notification is opened by default:

```ruby
notification.cascade_notify([
  { delay: 30.minutes, target: :slack },
  { delay: 2.hours, target: :email }
], stop_if: :resolved?, stop_on_open: false)
```

Cascades also stop when the notifiable no longer exists. Jobs enqueued by v2.7.x run with the same behavior as before. See [Stop conditions](Functions.md#stop-conditions).

### Idempotent notifications and progress updates

*notify* accepts *:event_key* option to generate only one notification for each target and event, and *:update_existing* option with *:event_version* to update the notification of the event with progress. Add the columns for event keys to your notifications table with ActiveRecord ORM:

```console
$ bin/rails generate activity_notification:add_event_key_to_notifications
$ bin/rails db:migrate
```

With Mongoid ORM, create the unique index with *bin/rails db:mongoid:create_indexes*. With Dynamoid ORM, no migration is needed. Notifications without *:event_key* option work without the columns. See [Idempotent notifications and progress updates](Functions.md#idempotent-notifications-and-progress-updates).

The default notifications index view replaces the displayed notification when it receives the same notification from Action Cable channels, instead of displaying it twice. If you generated the views with *activity_notification:views* generator and use progress updates, update the *received* function of your *index.html.erb* in the same way.
