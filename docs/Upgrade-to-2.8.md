# Upcoming Changes in v2.8.0

v2.8.0 is planned to include the following breaking changes to make the default configuration secure. They are not released yet, and the details may change before the release. v2.7.6 shows deprecation warnings for some of them, so that you can prepare with v2.7.x.

## Controllers and channels without Devise integration

The controllers and Action Cable channels without Devise integration (*NotificationsController*, *SubscriptionsController*, their API controllers, *NotificationChannel* and *NotificationApiChannel*) do not check that the requester is the target. v2.8.0 will make them reject requests by default unless your application configures how to authorize them.

To prepare, use the *:with_devise* routing option and *action_cable_with_devise* option, or authorize requests in your *config.parent_controller* and *config.parent_channel*. See [Securing the REST API](Functions.md#securing-the-rest-api) and [Subscribing notifications from channels](Functions.md#subscribing-notifications-from-channels).

## Order of setting the target in controllers

The controllers set the target from request parameters before the callbacks of *config.parent_controller* run. v2.8.0 will set the target after them, so that your authentication runs first. Callbacks in your parent controller will not be able to read *@target*.

## Action Cable channels while broadcasting is disabled

The Action Cable channels accept subscriptions even when broadcasting with Action Cable is disabled. v2.8.0 will reject subscriptions for targets that do not allow Action Cable broadcasting.

## Default of config.restrict_api_response_fields

The default value of *config.restrict_api_response_fields* will change from false to true. The REST API and the Action Cable API channel will embed associated records with only their id and printable_* method values.

v2.7.6 shows a deprecation warning when the option is not configured. Set it true or false explicitly in your initializer.

## Instance-level subscriptions from the subscription controllers

The subscription controllers will reject instance-level subscriptions unless the notifiable model defines *instance_subscription_allowed?(target, key)*.

v2.7.6 shows a deprecation warning when the method is not defined. Define it in your notifiable models that accept instance-level subscriptions. See [Instance-level subscriptions](Functions.md#instance-level-subscriptions).

## Default of config.api_group_members_limit

*config.api_group_members_limit* will have a default value, so that the REST API and the Action Cable API channel embed a limited number of the latest group members in each notification.

v2.7.6 adds the option with nil (no limit) as the default. Set it explicitly in your initializer.

## Configuration errors

The following settings show deprecation warnings in v2.7.6 and will raise *ActivityNotification::ConfigError* in v2.8.0:

* *config.enabled = false*. The option has no effect. Remove it from your initializer.
* *config.composite_key_delimiter* that can occur in class names, such as ':', with Dynamoid ORM. Use a delimiter such as '#' (default).
