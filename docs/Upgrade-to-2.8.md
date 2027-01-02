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
