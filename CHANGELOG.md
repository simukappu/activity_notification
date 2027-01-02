## 2.8.0 / Unreleased
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.6...v2.8.0)

Enhancements:

* Add `config.current_target_for_request`, `config.current_target_for_subscription` and the `:default_routes` routing option to use the signed-in target as the default target without Devise integration, such as with the authentication generator of Rails
* Add `:event_key` option to generate only one notification for each target and event, and `:update_existing` option with `:event_version` to update the notification of the event and broadcast it to Action Cable channels again. `activity_notification:migration` generator creates the columns, and `activity_notification:add_event_key_to_notifications` generator adds them to existing applications
* Add `stop_if` and `stop_on_open` options to `cascade_notify` to stop cascading notifications by the state of the notifiable, such as a resolved approval request, instead of only by opening the notification
* Document the authentication generator of Rails and the identifiers of Action Cable connections for the controllers and channels without Devise integration

Bug Fixes:

* Stop cascading notifications when the notifiable no longer exists, instead of raising `NoMethodError` in `CascadingNotificationJob`
* Return `id` of Mongoid models serialized with `only: [:id]`, such as group members embedded in API responses with `config.restrict_api_response_fields`

Dependency:

* Remove `jquery-rails`. The bundled views no longer use jQuery, and work with Rails UJS such as `rails-ujs` of Action View
* Remove `swagger-blocks`. The OpenAPI document of the REST API is shipped as `lib/activity_notification/openapi.json`, and the `ActivityNotification::Swagger` modules are removed
* Remove `i18n`, which `activesupport` already requires. `railties` is now the only runtime dependency

Breaking Changes:

* Reject requests to the controllers and subscriptions to the channels without Devise integration unless `config.authorize_target_request` and `config.authorize_target_subscription` are configured. See the [Upgrade Guide](docs/Upgrade-to-2.8.md)
* Set the target after the callbacks of `config.parent_controller` in the controllers without Devise integration, so that the callbacks can no longer read `@target`
* Reject Action Cable channel subscriptions for targets that do not allow Action Cable broadcasting
* Change defaults of `config.restrict_api_response_fields` to true, `config.api_group_members_limit` to 10 and `config.action_cable_reauthentication_interval` to 300
* Reject instance-level subscriptions from the subscription controllers unless the notifiable defines `instance_subscription_allowed?`, which returns false by default
* Authenticate subscribers of `NotificationWithDeviseChannel` with Warden of the Action Cable connection instead of decoding the session cookie, so that it works with any session store and runs the callbacks of Warden and Devise extensions. It rejects subscriptions when Warden is not available, such as on a standalone Action Cable server
* Create routes without target_id from the `:devise_default_routes` routing option also without the `:with_devise` option
* Raise `ActivityNotification::ConfigError` for `config.enabled = false` and for `config.composite_key_delimiter` that can occur in class names with Dynamoid ORM

## 2.7.6 / 2027-01-01
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.5...v2.7.6)

Security Fixes:

* Raise `ActivityNotification::ConfigError` when a route with `:with_devise` option reaches a controller without Devise authentication, such as a custom controller given by `:controller` option. Such routes served any target without authentication. Route to controllers inheriting from `*_with_devise` controllers
* Reject Action Cable channel subscriptions for `target_type` that is not a target model, and for `devise_type` that is not a Devise model, before querying the model
* Honor the inactivity timeout of Devise `:timeoutable` module in `NotificationWithDeviseChannel`

Bug Fixes:

* Fix the API controller templates of `activity_notification:controllers` generator, which declared the HTML controller classes instead of the API controller classes

Deprecations:

* Deprecate `config.enabled`, which has no effect. Setting it false shows a deprecation warning, and will raise `ActivityNotification::ConfigError` in 2.8.0
* Show a deprecation warning for `config.composite_key_delimiter` that can occur in class names, such as `':'`, with Dynamoid ORM. Such a delimiter can resolve keys of namespaced models to other models. It will raise `ActivityNotification::ConfigError` in 2.8.0
* Add `config.authorize_target_request` and `config.authorize_target_subscription` to authorize requests to the controllers and subscriptions to the Action Cable channels without Devise integration. They show a deprecation warning when they are not configured, and will be required in 2.8.0
* Show a deprecation warning when `config.restrict_api_response_fields` is not configured. Its default will change from false to true in 2.8.0
* Show a deprecation warning when the subscription controllers create an instance-level subscription to a notifiable model without `instance_subscription_allowed?`. Such subscriptions will be rejected in 2.8.0

Enhancements:

* Document that the Action Cable channels accept subscriptions while broadcasting is disabled, and that the controllers set the target before the callbacks of `config.parent_controller`
* Add `config.api_group_members_limit` to limit the group members embedded in each notification of the REST API and the Action Cable API channel. The default is nil (no limit) and will change in 2.8.0. The generated initializer sets 10
* Add `config.action_cable_reauthentication_interval` to check the session or the token of subscribers of the Action Cable channels with Devise integration again periodically, and stop streaming when it is no longer valid. The default is nil (check only when subscribing) and will change in 2.8.0
* Add [Upcoming Changes in v2.8.0](docs/Upgrade-to-2.8.md) to prepare for the breaking changes planned in 2.8.0

## 2.7.5 / 2026-12-31
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.4...v2.7.5)

Security Fixes:

* Fix `destroy_all` with Dynamoid ORM deleting notifications of all targets when a filter matches nothing, such as a blank `filtered_by_group_id` - [GHSA-4mhw-w428-m34g](https://github.com/simukappu/activity_notification/security/advisories/GHSA-4mhw-w428-m34g)
* Fix controllers changing view prefixes shared by all requests, which let a later request render a partial from another target's view directory - [GHSA-q9rc-qm6c-wf85](https://github.com/simukappu/activity_notification/security/advisories/GHSA-q9rc-qm6c-wf85)
* Authenticate the target in controllers with `:with_devise` before loading notifications and subscriptions, so that error responses do not reveal records of other targets. Requests for another target's records now always return 403 "Unauthorized target"
* Validate the session of `NotificationWithDeviseChannel` as Devise does, so that sessions invalidated by a password change and locked or unconfirmed users are rejected
* Reject `NotificationApiWithDeviseChannel` subscriptions with an unknown `uid`, an invalid token or non-String credentials in the same way, so that the response does not reveal registered `uid`s
* Make `subscribed` of notification channels private, so that clients cannot call it as an action to add stream handlers
* Replace a backtracking regular expression for `target_type` in controllers and channels, which was slow for crafted values on Ruby versions before 3.2
* HTML-escape the `view` of the Action Cable channel optional target when it is rendered as text with `i18n: true` or `fallback: :text`
* Escape `&`, `<` and `>` in user-written names in the default Slack template, so that they cannot add mentions or links. Custom Slack templates need the same escaping
* Apply `config.restrict_api_response_fields` to Action Cable API channel broadcasts, and remove `stored_*` copies of associated records from API responses when it is enabled
* Accept only existing records of notifiable models for instance-level subscriptions created through the subscription controllers. Other values now return 422. Override `instance_subscription_allowed?(target, key)` in your notifiable model to restrict which targets can subscribe (default true)
* Return `null` `notifiable_path` and `printable_notifiable_name` for notifications whose notifiable was deleted in API index responses, instead of failing the whole response with 500
* Query the group owner index in `group_member_exists?` with Dynamoid ORM instead of scanning the whole notifications table on every index request

Bug Fixes:

* Keep explicit `false` options of `acts_as_*` methods such as `acts_as_target action_cable_allowed: false`. They were ignored and the global defaults applied, so check these options in your models
* Make `only` and `except` options of `serializable_hash` work with Dynamoid models

Enhancements:

* Enable `config.restrict_api_response_fields` in the initializer created by `activity_notification:install` generator. The default value stays false for existing applications
* Document that channels and controllers without Devise integration do not authenticate requests, and that Devise Token Auth channels check tokens only at subscription
* Move only to same-origin URLs in the sample single page application

## 2.7.4 / 2026-11-14
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.3...v2.7.4)

Bug Fixes:

* Wait for the table deletion in `delete_all` of Dynamoid models. DynamoDB deletes tables asynchronously, so recreating the table could fail and the next operation raised `ResourceInUseException`

## 2.7.3 / 2026-11-13
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.2...v2.7.3)

Bug Fixes:

* Embed `target` in each subscription of the subscriptions API `index` response, as the `show` response and the API reference schema do. `config.restrict_api_response_fields` also applies to it
* Add `target_type`, `target_id`, `notifiable_type`, `notifiable_id` and the other polymorphic association types and ids to REST API responses with Dynamoid ORM, as with ActiveRecord and Mongoid ORMs and the API reference schema

## 2.7.2 / 2026-10-28
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.1...v2.7.2)

Security Fixes:

* Require an open token to open a notification with `open=true` in `move` action. GET requests are not protected from CSRF, so a cross-site link could mark notifications as opened. `move_notification_path_for` and `move_notification_url_for` add the token when `open: true` is specified, so links in notification emails and optional targets keep working. Links in emails sent before this version no longer open the notification. Use `PUT open` with `move=true` from API clients instead
* Return 400 instead of 500 for invalid `later_than` and `earlier_than` parameters in notification `index`, `open_all` and `destroy_all` actions
* Add `config.max_index_limit` (default 1000) to cap the `limit` parameter of notification and subscription index actions. It is also used when the `limit` parameter is not specified. Set `nil` to remove the cap

## 2.7.1 / 2026-10-28
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.7.0...v2.7.1)

Security Fixes:

* Fix XSS in `render_notification` for notification collections with `fallback: :text` or `i18n: true`. Interpolated notification parameters are now HTML-escaped, as they already were when rendering a single notification
* Do not start streaming in Action Cable channels when the subscription is rejected. Before this fix, a rejected subscription briefly streamed from the requested target's channel before it was stopped
* Reject more unsafe `custom_filter` forms with an `ArgumentError`: an array without bind parameters (e.g. `["1=1"]`), a hash with MongoDB JavaScript operators (`$where`, `$function`, `$accumulator`), and values other than an array or a hash such as `ActionController::Parameters`. `custom_filter` must be written by the application, not built from request parameters
* Enforce CSRF protection on `open_all` of the notifications API and `create` of the subscriptions API, which skipped the authenticity token check unlike the other API actions
* Add a Subresource Integrity hash to the push.js script tag in the default notification index view

## 2.7.0 / 2026-07-14
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.6.1...v2.7.0)

Security Fixes:

* Fix SQL injection via `custom_filter` in bulk notification endpoints (`open_all` / `destroy_all`) - [GHSA-h5xx-m7vj-5vg2](https://github.com/simukappu/activity_notification/security/advisories/GHSA-h5xx-m7vj-5vg2)
  * `NotificationsController#open_all` and `#destroy_all` no longer forward raw request parameters to the model layer. Only a permitted set of filter keys is passed, so `custom_filter` can no longer be supplied through HTTP requests.
  * `filtered_by_options` now rejects a raw SQL string `custom_filter` with an `ArgumentError`. The documented array form (`["created_at >= ?", time]`) and hash form remain supported.

Enhancements:

* Add `config.restrict_api_response_fields` option to limit embedded associated records in REST API responses to their id and printable_* values, disabled by default
* Document that REST API authentication is the host application's responsibility (`:with_devise`) and how to scope API response fields

## 2.6.1 / 2026-04-11
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.6.0...v2.6.1)

Bug Fixes:

* Fix generator file structure for add_notifiable_to_subscriptions migration - [#202](https://github.com/simukappu/activity_notification/issues/202)

## 2.6.0 / 2026-04-11
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.5.1...v2.6.0)

Enhancements:

* Add instance-level subscription support — subscribe to notifications from a specific notifiable instance, not just by notification key - [#202](https://github.com/simukappu/activity_notification/issues/202)
* Add email attachment support for notification emails with three-level configuration (global, target, notifiable) - [#154](https://github.com/simukappu/activity_notification/issues/154)
* Add documentation for `notification_email_allowed?` override - [#206](https://github.com/simukappu/activity_notification/pull/206)

Bug Fixes:

* Fix gem loading error without ActionCable when `eager_load` is true - [#200](https://github.com/simukappu/activity_notification/issues/200) [#201](https://github.com/simukappu/activity_notification/pull/201)
* Fix Rails 8.1 deprecation warnings for `resources` method in route definitions

Dependency:

* Update minimum Ruby version to 2.7.0 (required by Rails 7.0+)

Breaking Changes:

* **Migration required**: Add `notifiable_type` and `notifiable_id` columns to subscriptions table and update unique index. See the [Upgrade Guide](docs/Upgrade-to-2.6.md) for details.

## 2.5.1 / 2026-01-03
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.5.0...v2.5.1)

Enhancements:

* Allow use with Rails 8.1 - [#199](https://github.com/simukappu/activity_notification/issues/199)
* Optimize NotificationApi performance for large target collections with batch processing - [#148](https://github.com/simukappu/activity_notification/issues/148)

## 2.5.0 / 2026-01-02
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.4.1...v2.5.0)

Enhancements:

* Minimize files included in the distributed Gem
* Add CC (Carbon Copy) email notification functionality - [#107](https://github.com/simukappu/activity_notification/issues/107)
* Add cascading notification feature with sequential delivery and time-delayed escalation - [#127](https://github.com/simukappu/activity_notification/issues/127)

## 2.4.1 / 2025-12-31
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.4.0...v2.4.1)

Bug Fixes:

* Fix OpenAPI schema validation errors in Subscription model
* Fix Dynamoid ORM datetime format issue in optional_targets API response
* Fix OpenAPI parser deprecation warning by adding strict_reference_validation configuration

Dependency:

* Make Mongoid and Dynamoid optional dependencies - [#190](https://github.com/simukappu/activity_notification/issues/190)

## 2.4.0 / 2025-08-20
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.3.3...v2.4.0)

Enhancements:

* Support for Mongoid v9 - [#189](https://github.com/simukappu/activity_notification/issues/189)
* Support for Dynamoid v3.11.0+ (upgraded from v3.1.0) - [#188](https://github.com/simukappu/activity_notification/issues/188)
* Add bulk destroy notifications API - [#172](https://github.com/simukappu/activity_notification/issues/172)
* Add ids parameter to open_all notifications API - [#172](https://github.com/simukappu/activity_notification/issues/172)
* Add skip_validation option to open! method for notification handling - [#186](https://github.com/simukappu/activity_notification/issues/186) [#187](https://github.com/simukappu/activity_notification/pull/187)
* Add exception handling to Mailer jobs for missing notification - [#50](https://github.com/simukappu/activity_notification/issues/50)

Dependency:

* Remove support for Rails 5 and 6
* Update Mongoid dependency from development to runtime dependency - [#189](https://github.com/simukappu/activity_notification/issues/189)
* Update Dynamoid dependency from development to runtime dependency - [#188](https://github.com/simukappu/activity_notification/issues/188)

## 2.3.3 / 2025-01-13
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.3.2...v2.3.3)

Enhancements:

* Allow use with Rails 8.0 - [#182](https://github.com/simukappu/activity_notification/pull/182) [#183](https://github.com/simukappu/activity_notification/issues/183)

## 2.3.2 / 2024-09-23
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.3.1...v2.3.2)

Enhancements:

* Allow use with Rails 7.2 - [#180](https://github.com/simukappu/activity_notification/pull/180) [#181](https://github.com/simukappu/activity_notification/issues/181)

## 2.3.1 / 2024-07-23
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.3.0...v2.3.1)

Bug Fixes:

* Fix serialize arguments for Rails 7.1 - [#178](https://github.com/simukappu/activity_notification/issues/178) [#179](https://github.com/simukappu/activity_notification/pull/179)

## 2.3.0 / 2024-06-02
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.2.4...v2.3.0)

Enhancements:

* Allow use with Rails 7.1 - [#173](https://github.com/simukappu/activity_notification/issues/173) [#177](https://github.com/simukappu/activity_notification/pull/177)

## 2.2.4 / 2023-03-20
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.2.3...v2.2.4)

Bug Fixes:

* Fix broken serialization with Rails security patch - [#166](https://github.com/simukappu/activity_notification/issues/166) [#167](https://github.com/simukappu/activity_notification/pull/167)

## 2.2.3 / 2022-02-12
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.2.2...v2.2.3)

Enhancements:

* Allow use with Rails 7.0 - [#164](https://github.com/simukappu/activity_notification/issues/164) [#165](https://github.com/simukappu/activity_notification/pull/165)
* Add *rescue_optional_target_errors* config option to capture errors on optional targets - [#155](https://github.com/simukappu/activity_notification/issues/155) [#156](https://github.com/simukappu/activity_notification/pull/156)
* Remove type definition from several columns with nullable and multiple type in OpenAPI schema

## 2.2.2 / 2021-04-18
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.2.1...v2.2.2)

Enhancements:

* Configure default subscriptions for emails and optional targets - [#159](https://github.com/simukappu/activity_notification/issues/159) [#160](https://github.com/simukappu/activity_notification/pull/160)
* Upgrade gem dependency in tests with Rails 6.1 - [#152](https://github.com/simukappu/activity_notification/issues/152)

## 2.2.1 / 2021-01-24
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.2.0...v2.2.1)

Enhancements:

* Allow use with Rails 6.1 - [#152](https://github.com/simukappu/activity_notification/issues/152)

## 2.2.0 / 2020-12-05
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.1.4...v2.2.0)

Enhancements:

* Remove support for Rails 4.2 - [#151](https://github.com/simukappu/activity_notification/issues/151)
* Turn on deprecation warnings in RSpec testing for Ruby 2.7 - [#122](https://github.com/simukappu/activity_notification/issues/122)
* Remove Ruby 2.7 deprecation warnings - [#122](https://github.com/simukappu/activity_notification/issues/122)

Breaking Changes:

* Specify DynamoDB global secondary index name
* Update additional fields to store into DynamoDB when *config.store_with_associated_records* is true

## 2.1.4 / 2020-11-07
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.1.3...v2.1.4)

Enhancements:

* Make *Common#to_class_name* method return base_class name in order to work with STI models - [#89](https://github.com/simukappu/activity_notification/issues/89) [#139](https://github.com/simukappu/activity_notification/pull/139)

Bug Fixes:

* Rename *Notifiable#notification_action_cable_allowed?* to *notifiable_action_cable_allowed?* to fix duplicate method name error - [#138](https://github.com/simukappu/activity_notification/issues/138)
* Fix hash syntax in swagger schemas - [#146](https://github.com/simukappu/activity_notification/issues/146) [#147](https://github.com/simukappu/activity_notification/pull/147)

## 2.1.3 / 2020-08-11
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.1.2...v2.1.3)

Enhancements:

* Enable to use namespaced model - [#132](https://github.com/simukappu/activity_notification/pull/132)

Bug Fixes:

* Fix mongoid any_of selector error in filtered_by_group scope - [MONGOID-4887](https://jira.mongodb.org/browse/MONGOID-4887)

## 2.1.2 / 2020-02-24
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.1.1...v2.1.2)

Bug Fixes:

* Fix scope of uniqueness validation in subscription model with mongoid - [#126](https://github.com/simukappu/activity_notification/issues/126) [#128](https://github.com/simukappu/activity_notification/pull/128)
* Fix uninitialized constant DeviseTokenAuth when *config.eager_load = true* - [#129](https://github.com/simukappu/activity_notification/issues/129)

## 2.1.1 / 2020-02-11
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.1.0...v2.1.1)

Bug Fixes:

* Fix eager_load by autoloading VERSION - [#124](https://github.com/simukappu/activity_notification/issues/124) [#125](https://github.com/simukappu/activity_notification/pull/125)

## 2.1.0 / 2020-02-04
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v2.0.0...v2.1.0)

Enhancements:

* Add API mode using notification and subscription API controllers - [#108](https://github.com/simukappu/activity_notification/issues/108) [#113](https://github.com/simukappu/activity_notification/issues/113)
* Add API controllers integrated with Devise Token Auth - [#108](https://github.com/simukappu/activity_notification/issues/108) [#113](https://github.com/simukappu/activity_notification/issues/113)
* Add sample single page application working with REST API backend - [#108](https://github.com/simukappu/activity_notification/issues/108) [#113](https://github.com/simukappu/activity_notification/issues/113)
* Move Action Cable broadcasting to optional targets - [#111](https://github.com/simukappu/activity_notification/issues/111)
* Add Action Cable API channels publishing formatted JSON - [#111](https://github.com/simukappu/activity_notification/issues/111)
* Rescue and skip error in optional_targets - [#103](https://github.com/simukappu/activity_notification/issues/103)
* Add *later_than* and *earlier_than* filter options to notification index API - [#108](https://github.com/simukappu/activity_notification/issues/108)
* Add key uniqueness validation to subscription model - [#119](https://github.com/simukappu/activity_notification/issues/119)
* Make mailer headers more configurable to set custom *from*, *reply_to* and *message_id* - [#116](https://github.com/simukappu/activity_notification/pull/116)
* Allow use and test with Rails 6.0 release - [#102](https://github.com/simukappu/activity_notification/issues/102)

Breaking Changes:

* Change HTTP POST method of open notification and subscription methods into PUT method
* Make *Target#open_all_notifications* return opened notification records instead of their count
* Make *Subscriber#create_subscription* raise *ActivityNotification::RecordInvalidError* when the request is invalid - [#119](https://github.com/simukappu/activity_notification/pull/119)

## 2.0.0 / 2019-08-09
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.7.1...v2.0.0)

Enhancements:

* Add push notification with Action Cable - [#101](https://github.com/simukappu/activity_notification/issues/101)
* Allow use with Rails 6.0 - [#102](https://github.com/simukappu/activity_notification/issues/102)
* Add Amazon DynamoDB support using Dynamoid
* Add *ActivityNotification.config.store_with_associated_records* option
* Add test case using Mongoid orm with ActiveRecord application
* Publish demo application on Heroku

Bug Fixes:

* Fix syntax error of a default view *_default_without_grouping.html.erb*

Deprecated:

* Remove deprecated *ActivityNotification.config.table_name* option

## 1.7.1 / 2019-04-30
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.7.0...v1.7.1)

Enhancements:

* Use after_commit for tracked callbacks instead of after_create and after_update - [#99](https://github.com/simukappu/activity_notification/issues/99)

## 1.7.0 / 2018-12-09
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.6.1...v1.7.0)

Enhancements:

* Support asynchronous notification API - [#29](https://github.com/simukappu/activity_notification/issues/29)

Bug Fixes:

* Fix migration generator to specify the Rails release in generated migration files for Rails 5.x - [#96](https://github.com/simukappu/activity_notification/issues/96)

Breaking Changes:

* Change method name of *Target#notify_to* into *Target#receive_notification_of* to avoid ambiguous method name with *Notifiable#notify_to* - [#88](https://github.com/simukappu/activity_notification/issues/88)

## 1.6.1 / 2018-11-19
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.6.0...v1.6.1)

Enhancements:

* Update README.md to describe how to customize email subject - [#93](https://github.com/simukappu/activity_notification/issues/93)

Bug Fixes:

* Fix *notify_all* method to handle single notifiable target models - [#88](https://github.com/simukappu/activity_notification/issues/88)

## 1.6.0 / 2018-11-11
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.5.1...v1.6.0)

Enhancements:

* Add simple default routes with devise integration - [#64](https://github.com/simukappu/activity_notification/issues/64)
* Add *:routing_scope* option to support routes with scope - [#56](https://github.com/simukappu/activity_notification/issues/56)

Bug Fixes:

* Update *Subscription.optional_targets* into HashWithIndifferentAccess to fix subscriptions with mongoid

## 1.5.1 / 2018-08-26
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.5.0...v1.5.1)

Enhancements:

* Allow configuration of custom mailer templates directory - [#32](https://github.com/simukappu/activity_notification/pull/32)
* Make Notifiable#notifiable_path to work when it is defined in a superclass - [#45](https://github.com/simukappu/activity_notification/pull/45)

Bug Fixes:

* Fix mongoid development dependency to work with bullet - [#72](https://github.com/simukappu/activity_notification/issues/72)
* Remove duplicate scope of filtered_by_type since it is also defined in API - [#78](https://github.com/simukappu/activity_notification/pull/78)
* Fix a bug in Subscriber concern about lack of arguments - [#80](https://github.com/simukappu/activity_notification/issues/80)

## 1.5.0 / 2018-05-05
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.4.4...v1.5.0)

Enhancements:

* Allow use with Rails 5.2
* Enhancements for using the gem with i18n
  * Symbolize parameters for i18n interpolation
  * Allow pluralization in i18n translation 
  * Update render method to use plain

Bug Fixes:

* Fix a doc bug for controllers template

## 1.4.4 / 2017-11-18
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.4.3...v1.4.4)

Enhancements:

* Enable Amazon SNS optional target to use aws-sdk v3 service specific gems

Bug Fixes:

* Fix error calling #notify for callbacks in *tracked_option*
* Fix *unopened_group_member_notifier_count* and *opened_group_member_notifier_count* error when using a custom table name

## 1.4.3 / 2017-09-16
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.4.2...v1.4.3)

Enhancements:

* Add *:pass_full_options* option to *NotificationApi#notify* passing the entire options to notification targets

Bug Fixes:

* Add `{ optional: true }` for *:group* and *:notifier* when it is used with Rails 5

## 1.4.2 / 2017-07-22
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.4.1...v1.4.2)

Enhancements:

* Add function to override the subject of notification email

Bug Fixes:

* Fix a bug which ActivityNotification.config.mailer configuration was ignored

## 1.4.1 / 2017-05-17
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.4.0...v1.4.1)

Enhancements:

* Remove dependency on *activerecord* from gemspec

## 1.4.0 / 2017-05-10
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.3.0...v1.4.0)

Enhancements:

* Allow use with Rails 5.1
* Allow mongoid models as *Target* and *Notifiable* models
* Add functions for automatic tracked notifications
* Enable *render_notification_of* view helper method to use *:as_latest_group_member* option

Bug Fixes:

* Fix illegal ActiveRecord query in *Notification#uniq_keys* and *Subscription#uniq_keys* for MySQL and PostgreSQL database

Breaking Changes:

* Update type of polymorphic id field in *Notification* and *Subscription* models from Integer to String

## 1.3.0 / 2017-04-07
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.2.1...v1.3.0)

Enhancements:

* Suport Mongoid ORM to store *Notification* and *Subscription* records
  * Separate *Notification* and *Subscription* models into ORMs and make them load from ORM selector
  * Update query logic in *Notification* and *Subscription* models for Mongoid
* Make *:dependent_notifications* option in *acts_as_notifiable* separate into each target configuration
* Add *overriding_notification_template_key* to *Notifiable* model for *Renderable*
* Enable Devise integration to use models with single table inheritance

## 1.2.1 / 2017-01-06
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.2.0...v1.2.1)

Enhancements:

* Support default Slack optional target with *slack-notifier* 2.0.0

Breaking Changes:

* Rename *:slack_name* initializing parameter and template parameter of default Slack optional target to *:target_username*

## 1.2.0 / 2017-01-06
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.1.0...v1.2.0)

Enhancements:

* Add optional target function
  * Optional target development framework
  * Subscription management for optional targets
  * Amazon SNS client as default optional target implementation
  * Slack client as default optional target implementation
* Add *:restrict_with_+* and *:update_group_and_+* options to *:dependent_notifications* of *acts_as_notifiable*

## 1.1.0 / 2016-12-18
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.0.2...v1.1.0)

Enhancements:

* Add subscription management framework
  * Subscription management model and API
  * Default subscription controllers, routing and views
  * Add *Subscriber* role configuration to *Target* role
* Add *:as_latest_group_member* option to batch mailer API
* Add *:group_expiry_delay* option to notification API

Bug Fixes:

* Fix unserializable error in *Target#send_batch_unopened_notification_email* since unnecessary options are passed to mailer

Breaking Changes:

* Remove *notifiable_type* from the argument of overridden method or configured lambda function with *:batch_email_allowed* option in *acts_as_target* role

## 1.0.2 / 2016-11-14
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.0.1...v1.0.2)

Bug Fixes:

* Fix migration and notification generator's path

## 1.0.1 / 2016-11-05
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v1.0.0...v1.0.1)

Enhancements:

* Add function to send batch email notification
  * Batch mailer API
  * Default batch notification email templates
  * *Target* role configuration for batch email notification
* Improve target API
  * Add *:reverse*, *:with_group_members*, *:as_latest_group_member* and *:custom_filter* options to API loading notification index
  * Add methods to get notifications for specified target type grouped by targets like *Target#notification_index_map*
* Arrange default notification email view templates

Breaking Changes:

* Use instance variable `@notification.notifiable` instead of `@notifiable` in notification email templates

## 1.0.0 / 2016-10-06
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v0.0.10...v1.0.0)

Enhancements:

* Improve notification API
  * Add methods to count distinct group members or notifiers like *group_member_notifier_count*
  * Update *send_later* argument of *send_notification_email* method to options hash argument
* Improve target API
  * Update *notification_index* API to automatically load opened notifications with unopend notifications
* Improve acts_as roles
  * Add *acts_as_group* role
  * Add *printable_name* configuration for all roles
  * Add *:dependent_notifications* option to *acts_as_notifiable* to make handle notifications with deleted notifiables
* Arrange default notification view templates
* Arrange bundled test application
* Make default rails version 5.0 and update gem dependency

Breaking Changes:

* Rename `config.opened_limit` configuration parameter to `config.opened_index_limit`
  * http://github.com/simukappu/activity_notification/commit/591e53cd8977220f819c11cd702503fc72dd1fd1

## 0.0.10 / 2016-09-11
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v0.0.9...v0.0.10)

Enhancements:

* Improve controller action and notification API
  * Add filter options to *NotificationsController#open_all* action and *Target#open_all_of* method
* Add source documentation with YARD
* Support rails 5.0 and update gem dependency

Bug Fixes:

* Fix *Notification#notifiable_path* method to be called with key
* Add including *PolymorphicHelpers* statement to *seed.rb* in test application to resolve String extention

## 0.0.9 / 2016-08-19
[Full Changelog](http://github.com/simukappu/activity_notification/compare/v0.0.8...v0.0.9)

Enhancements:

* Improve acts_as roles
  * Enable models to be configured by acts_as role without including statement
  * Disable email notification as default and add email configurations to acts_as roles
  * Remove *:skip_email* option from *acts_as_target*
* Update *Renderable#text* method to use `"#{key}.text"` field in i18n properties
  
Bug Fixes:

* Fix wrong method name of *Notification#notifiable_path*

## 0.0.8 / 2016-07-31
* First release
