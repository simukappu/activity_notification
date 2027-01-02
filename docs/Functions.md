## Functions

### Email notification

*activity_notification* provides email notification to the notification targets.

#### Mailer setup

Set up SMTP server configuration for *ActionMailer*. Then, you need to set up the default URL options for the *activity_notification* mailer in each environment. Here is a possible configuration for *config/environments/development.rb*:

```ruby
config.action_mailer.default_url_options = { host: 'localhost', port: 3000 }
```

Email notification is disabled as default. You can configure it to enable email notification in initializer *activity_notification.rb*.

```ruby
config.email_enabled = true
```

You can also configure them for each model by *acts_as roles* like these:

```ruby
class User < ActiveRecord::Base
  # Example using confirmed_at of devise field
  # to decide whether activity_notification sends notification email to this user
  acts_as_target email: :email, email_allowed: :confirmed_at
end
```

```ruby
class Comment < ActiveRecord::Base
  belongs_to :article
  belongs_to :user

  acts_as_notifiable :users,
    targets: ->(comment, key) {
      ([comment.article.user] + comment.article.reload.commented_users.to_a - [comment.user]).uniq
    },
    # Allow notification email
    email_allowed: true,
    notifiable_path: :article_notifiable_path

  def article_notifiable_path
    article_path(article)
  end
end
```

You can also control email delivery per-notification by overriding `notification_email_allowed?` on the notifiable model:

```ruby
class Comment < ActiveRecord::Base
  # ...acts_as_notifiable configuration...

  def notification_email_allowed?(target, key)
    # Example: skip email for comments on draft articles
    !article.draft?
  end
end
```

#### Sender configuration

You can configure the notification *"from"* address inside of *activity_notification.rb* in two ways.

Using a simple email address as *String*:

```ruby
config.mailer_sender = 'your_notification_sender@example.com'
```

Using a *Proc* to configure the sender based on the *notification.key*:

```ruby
config.mailer_sender = ->(key){ key == 'inquiry.post' ? 'support@example.com' : 'noreply@example.com' }
```

#### Email templates

*activity_notification* will look for email template in a similar way as notification views, but the view file name does not start with an underscore. For example, if you have a notification with *:key* set to *"notification.comment.reply"* and target_type *users*, the gem will look for a partial in *app/views/activity_notification/mailer/users/comment/reply.html.(|erb|haml|slim|something_else)*.

If this template is missing, the gem will use *default* as the target type which means *activity_notification/mailer/default/default.html.(|erb|haml|slim|something_else)*.

#### Email subject

*activity_notification* will use `"Notification of #{@notification.notifiable.printable_type.downcase}"` as default email subject. If it is defined, *activity_notification* will resolve email subject from *overriding_notification_email_subject* method in notifiable models. You can customize email subject like this:

```ruby
class Comment < ActiveRecord::Base
  belongs_to :article
  belongs_to :user

  acts_as_notifiable :users,
    targets: ->(comment, key) {
      ([comment.article.user] + comment.article.reload.commented_users.to_a - [comment.user]).uniq
    },
    notifiable_path: :article_notifiable_path

  def overriding_notification_email_subject(target, key)
    if key == "comment.create"
      "New comment to your article!"
    else
      "Notification for new comments!"
    end
  end
end

```

If you use i18n for email, you can configure email subject in your locale files. See [i18n for email](#i18n-for-email).

#### Other header fields

Similarly to the [Email subject](#email-subject), the `From`, `Reply-To`, `CC` and `Message-ID` headers are configurable per notifiable model. From and reply to will override the `config.mailer_sender` config setting.

```ruby
class Comment < ActiveRecord::Base
  belongs_to :article
  belongs_to :user

  acts_as_notifiable :users,
    targets: ->(comment, key) {
      ([comment.article.user] + comment.article.commented_users.to_a - [comment.user]).uniq
    },
    notifiable_path: :article_notifiable_path

  def overriding_notification_email_from(target, key)
    "no-reply.article@example.com"
  end

  def overriding_notification_email_reply_to(target, key)
    "no-reply.article+comment-#{self.id}@example.com"
  end

  def overriding_notification_email_cc(target, key)
    # CC the article author on comment notifications
    if key == "comment.create"
      article.user.email
    else
      nil
    end
  end

  def overriding_notification_email_message_id(target, key)
    "https://www.example.com/article/#{article.id}@example.com/"
  end
end
```

#### CC (Carbon Copy) configuration

*activity_notification* supports CC (Carbon Copy) email addresses at three levels with the following priority order:

1. **Notifiable model override** (highest priority) - using `overriding_notification_email_cc` method
2. **Target model method** - using `mailer_cc` method  
3. **Global configuration** - using `config.mailer_cc` setting

##### Global CC configuration

You can configure global CC recipients in *activity_notification.rb* initializer as *String*, *Array*, or *Proc*:

```ruby
# Single CC recipient for all notifications
config.mailer_cc = 'admin@example.com'

# Multiple CC recipients for all notifications
config.mailer_cc = ['admin@example.com', 'support@example.com']

# Dynamic CC based on notification key
config.mailer_cc = ->(key) {
  if key.include?('urgent')
    ['urgent@example.com', 'manager@example.com']
  else
    'admin@example.com'
  end
}
```

##### Target-level CC configuration

You can define `mailer_cc` method in your target model to set CC recipients for that specific target:

```ruby
class User < ActiveRecord::Base
  acts_as_target
  belongs_to :team_lead, class_name: 'User'

  # Return single or multiple CC addresses
  def mailer_cc
    team_lead.present? ? team_lead.email : 'admin@example.com'
  end
end
```

##### Notifiable-level CC override

For the most granular control, implement `overriding_notification_email_cc` in your notifiable model to set CC per notification type:

```ruby
class Article < ActiveRecord::Base
  acts_as_notifiable :users,
    targets: ->(article, key) { [article.user] }

  def overriding_notification_email_cc(target, key)
    case key
    when 'article.published'
      ['editor@example.com', 'marketing@example.com']
    when 'article.flagged'
      'moderation@example.com'
    else
      nil # Falls back to target's mailer_cc or global config
    end
  end
end
```

#### Email attachments

*activity_notification* supports email attachments at three levels with the same priority order as CC:

1. **Notifiable model override** (highest priority) - using `overriding_notification_email_attachments` method
2. **Target model method** - using `mailer_attachments` method
3. **Global configuration** - using `config.mailer_attachments` setting

Attachments are specified as a Hash (or Array of Hashes) with `:filename` and either `:content` (binary data) or `:path` (local file path). An optional `:mime_type` can be provided; otherwise it is inferred from the filename.

##### Global attachment configuration

Configure default attachments in *activity_notification.rb* initializer:

```ruby
# Single attachment from a local file
config.mailer_attachments = {
  filename: 'terms.pdf',
  path: Rails.root.join('public', 'terms.pdf')
}

# Multiple attachments
config.mailer_attachments = [
  { filename: 'logo.png', path: Rails.root.join('app/assets/images/logo.png') },
  { filename: 'terms.pdf', path: Rails.root.join('public', 'terms.pdf') }
]

# Dynamic attachments based on notification key
config.mailer_attachments = ->(key) {
  if key.include?('invoice')
    { filename: 'invoice.pdf', content: generate_invoice_pdf }
  else
    nil # No attachments
  end
}
```

##### Target-level attachment configuration

Define `mailer_attachments` method in your target model:

```ruby
class User < ActiveRecord::Base
  acts_as_target

  def mailer_attachments
    if admin?
      { filename: 'admin_guide.pdf', path: Rails.root.join('docs', 'admin_guide.pdf') }
    else
      nil # Falls back to global config
    end
  end
end
```

##### Notifiable-level attachment override

For per-notification attachments, implement `overriding_notification_email_attachments` in your notifiable model:

```ruby
class Invoice < ActiveRecord::Base
  acts_as_notifiable :users,
    targets: ->(invoice, key) { [invoice.user] }

  def overriding_notification_email_attachments(target, key)
    { filename: "invoice_#{number}.pdf", content: generate_pdf }
  end
end
```

#### i18n for email

The subject of notification email can be put in your locale *.yml* files as **mail_subject** field:

```yaml
notification:
  user:
    comment:
      post:
        text: "<p>Someone posted comments to your article</p>"
        mail_subject: 'New comment to your article'
```

### Batch email notification

*activity_notification* provides batch email notification to the notification targets. You can send notification email daily, hourly or weekly and so on with a scheduler like *whenever*.

#### Batch mailer setup

Set up SMTP server configuration for *ActionMailer* and the default URL options for the *activity_notification* mailer in each environment.

Batch email notification is disabled as default. You can configure it to enable email notification in initializer *activity_notification.rb* like single email notification.

```ruby
config.email_enabled = true
```

You can also configure them for each target model by *acts_as_target* role like this.

```ruby
class User < ActiveRecord::Base
  # Example using confirmed_at of devise field
  # to decide whether activity_notification sends batch notification email to this user
  acts_as_target email: :email, batch_email_allowed: :confirmed_at
end
```

Then, you can send batch notification email for unopened notifications only to the all specified targets with *batch_key*.

```ruby
# Send batch notification email to the users with unopened notifications
User.send_batch_unopened_notification_email(batch_key: 'batch.comment.post')
```

You can also add conditions to filter notifications, like this:

```ruby
# Send batch notification email to the users with unopened notifications of specified key in 1 hour
User.send_batch_unopened_notification_email(batch_key: 'batch.comment.post', filtered_by_key: 'comment.post', custom_filter: ["created_at >= ?", time.hour.ago])
```

*custom_filter* accepts an array of a SQL fragment with bind parameters or a hash of conditions. Write it in your application code and never build it from request parameters, since it is passed to the ORM query layer as is. A raw SQL string, an array without bind parameters and MongoDB JavaScript operators (`$where`, `$function` and `$accumulator`) are rejected with `ArgumentError`.

#### Batch sender configuration

*activity_notification* uses same sender configuration of real-time email notification as batch email sender.
You can configure *config.mailer_sender* as simply *String* or *Proc* based on the *batch_key*:

```ruby
config.mailer_sender = ->(batch_key){ batch_key == 'batch.inquiry.post' ? 'support@example.com' : 'noreply@example.com' }
```

*batch_key* is specified by **:batch_key** option. If this option is not specified, the key of the first notification will be used as *batch_key*.

#### Batch email templates

*activity_notification* will look for batch email template in the same way as email notification using *batch_key*.

#### Batch email subject

*activity_notification* will resolve batch email subject as the same way as [email subject](#email-subject) with *batch_key*.

If you use i18n for batch email, you can configure batch email subject in your locale files. See [i18n for batch email](#i18n-for-batch-email).

#### i18n for batch email

The subject of batch notification email also can be put in your locale *.yml* files as **mail_subject** field for *batch_key*.

```yaml
notification:
  user:
    batch:
      comment:
        post:
          mail_subject: 'New comments to your article'
```

### Grouping notifications

*activity_notification* provides the function for automatically grouping notifications. When you created a notification like this, all *unopened* notifications to the same target will be grouped by *article* set as **:group** options:

```ruby
@comment.notify :users key: 'comment.post', group: @comment.article
```

When you use default notification view, it is helpful to configure **acts_as_notification_group** (or *acts_as_group*) with *:printable_name* option to render group instance.

```ruby
class Article < ActiveRecord::Base
  belongs_to :user
  acts_as_notification_group printable_name: ->(article) { "article \"#{article.title}\"" }
end
```

You can use **group_owners_only** scope to filter owner notifications representing each group:

```ruby
# custom_notifications_controller.rb
def index
  @notifications = @target.notifications.group_owners_only
end
```
*notification_index* and *notification_index_with_attributes* methods also use *group_owners_only* scope internally.

And you can render them in a view like this:
```erb
<% if notification.group_member_exists? %>
  <%= "#{notification.notifier.name} and #{notification.group_member_count} other users" %>
<% else %>
  <%= "#{notification.notifier.name}" %>
<% end %>
<%= "posted comments to your article \"#{notification.group.title}\"" %>
```

This presentation will be shown to target users as *Kevin and 7 other users posted comments to your article "Let's use Ruby"*.

You can also use `%{group_member_count}`, `%{group_notification_count}`, `%{group_member_notifier_count}` and `%{group_notifier_count}` in i18n text as a field:

```yaml
notification:
  user:
    comment:
      post:
        text: "<p>%{notifier_name} and %{group_member_notifier_count} other users posted %{group_notification_count} comments to your article</p>"
        mail_subject: 'New comment to your article'
```

Then, you will see *"Kevin and 7 other users posted 10 comments to your article"*.

### Idempotent notifications and progress updates

Background jobs and external agents can retry, resume, or deliver the same event more than once. *activity_notification* provides event keys to generate only one notification for each target and event, and to update the notification of the event with progress.

#### Idempotent notifications with event keys

Pass **:event_key** option so that the same event does not create duplicate notifications for the same target:

```ruby
@agent_run.notify :users, key: 'agent_run.completed', event_key: "agent_run/#{@agent_run.id}/completed"
```

A notification is unique by its target and event key. When the target already has the notification with the same event key, *notify* returns the existing notification, and does not send email or publish to optional targets, including Action Cable channels, again. Notifications without event keys work as before.

*Notification#event_result* of the returned notifications tells the result: *:created* for a new notification, *:duplicated* for an existing notification, *:updated* for an updated notification, *:stale* for an existing notification not updated with an older event, and nil for notifications without event keys.

The event key is a String of 191 characters or less. Delivery to external channels is not exactly-once. A job that fails after creating the notification and before delivering to an optional target does not deliver again when it retries.

#### Progress updates

Pass **:update_existing** option with **:event_version** to update the notification of the same event in place:

```ruby
@agent_run.notify :users, key: 'agent_run.progress', event_key: "agent_run/#{@agent_run.id}/progress",
  parameters: { progress: 60 }, event_version: @agent_run.progress_version, update_existing: true
```

The first call creates the notification as usual. Later calls replace the parameters of the notification and broadcast it to the Action Cable channels again, only when *:event_version* is greater than the stored event version. Older or duplicate events are ignored, so that a newer state is not overwritten by an older event. Use an increasing Integer as *:event_version*, such as a sequence number or a timestamp in milliseconds.

Updates do not send email or publish to optional targets other than Action Cable channels, and do not change the opened state of the notification. The [default notifications index view](/app/views/activity_notification/notifications/default/index.html.erb) replaces the displayed notification with the updated one. If you use your own views with Action Cable, replace the element of the notification with the same *id* in the received message.

#### Database setup for event keys

The notifications table needs *event_key* and *event_version* columns and a unique index on the target and the event key. *activity_notification:migration* generator creates them for new applications. For applications created with earlier versions, generate the migration to add them:

```console
$ bin/rails generate activity_notification:add_event_key_to_notifications
$ bin/rails db:migrate
```

*:event_key* option raises *ActivityNotification::ConfigError* until the columns exist. Other notifications work without the columns.

With Mongoid ORM, create the unique index of the notifications with *bin/rails db:mongoid:create_indexes*. Without the index, concurrent requests can still create duplicate notifications. With Dynamoid ORM, the notification of an event is stored with the ID derived from the target and the event key, and DynamoDB writes it only when the ID does not exist, so no index is needed.

### Cascading notifications

*activity_notification* provides cascading notifications that enable progressive notification escalation through multiple channels with time delays. This ensures important notifications are not missed while avoiding unnecessary interruptions when users have already engaged with earlier notification channels.

#### How cascading notifications work

Cascading notifications automatically send notifications through different channels (Slack, Email, SMS, etc.) with configurable time delays, but only if the user hasn't already read the notification:

1. User gets an in-app notification
2. ⏱️ Wait 10 minutes → Still unread? Send Slack message  
3. ⏱️ Wait 10 more minutes → Still unread? Send Email
4. ⏱️ Wait 30 more minutes → Still unread? Send SMS

If the user reads the notification at any point, the cascade stops automatically. You can also stop the cascade by the state of the notifiable, see [Stop conditions](#stop-conditions).

#### Basic usage

```ruby
# Create a notification
notification = Notification.create!(
  target: user,
  notifiable: comment,
  key: 'comment.reply'
)

# Setup cascade: Slack after 10 min, Email after another 10 min
cascade_config = [
  { delay: 10.minutes, target: :slack },
  { delay: 10.minutes, target: :email }
]

# Start the cascade
notification.cascade_notify(cascade_config)
```

#### Configuration options

Each step in the cascade requires:

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `delay` | Duration | Yes | How long to wait (e.g., `10.minutes`, `1.hour`) |
| `target` | Symbol/String | Yes | Optional target name (`:slack`, `:email`, etc.) |
| `options` | Hash | No | Custom options to pass to the target |

#### Advanced usage

**Immediate first notification:**
```ruby
# Send Slack immediately, then email if still unread
cascade_config = [
  { delay: 5.minutes, target: :slack },
  { delay: 10.minutes, target: :email }
]

notification.cascade_notify(cascade_config, trigger_first_immediately: true)
```

**With custom options:**
```ruby
cascade_config = [
  { 
    delay: 5.minutes, 
    target: :slack,
    options: { channel: '#urgent' }
  },
  { 
    delay: 10.minutes, 
    target: :email
  }
]

notification.cascade_notify(cascade_config)
```

**Integration with notification creation:**
```ruby
# In your controller
comment = Comment.create!(comment_params)

# Create notifications
comment.notify(:users, key: 'comment.new')

# Add cascade to all created notifications
comment.notifications.each do |notification|
  cascade_config = [
    { delay: 10.minutes, target: :slack },
    { delay: 30.minutes, target: :email }
  ]
  notification.cascade_notify(cascade_config)
end
```

#### Stop conditions

By default, a cascade stops when the notification is opened. For notifications that ask the target to act, such as approval requests, opening the notification does not mean the request is resolved. Use `stop_if` to stop the cascade by the state of the notifiable, and `stop_on_open: false` to continue the cascade after the notification is opened.

```ruby
class Approval < ActiveRecord::Base
  acts_as_notifiable :users, targets: ->(approval, key) { [approval.approver] }

  def resolved?
    approved? || rejected?
  end
end

notification.cascade_notify(
  [
    { delay: 30.minutes, target: :slack },
    { delay: 2.hours,    target: :email }
  ],
  stop_if: :resolved?,
  stop_on_open: false
)
```

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `stop_if` | Symbol/String | `nil` | Name of a public method of the notifiable. The cascade stops when the method returns a truthy value |
| `stop_on_open` | Boolean | `true` | Whether the cascade stops when the notification is opened |

- The cascade checks the conditions before each step, including the first step sent with `trigger_first_immediately: true`. Each job loads the notification and the notifiable again, so the conditions see their latest state
- `cascade_notify` returns `false` without scheduling any step if the conditions already hold
- The cascade also stops when the notifiable no longer exists
- `stop_if` accepts only a method name, not a Proc, because the conditions are passed to background jobs. `cascade_notify` raises `ArgumentError` if the notifiable does not respond to the method

#### Prerequisites

Before using cascading notifications, ensure:

1. **Optional targets are configured** on your notifiable models
2. **ActiveJob is configured** (default in Rails)
3. **Job queue is running** (Sidekiq, Delayed Job, etc.)

#### Common patterns

**Urgent notifications (fast escalation):**
```ruby
URGENT_CASCADE = [
  { delay: 2.minutes, target: :slack },
  { delay: 5.minutes, target: :email },
  { delay: 10.minutes, target: :sms }
].freeze
```

**Normal notifications (gentle escalation):**
```ruby
NORMAL_CASCADE = [
  { delay: 30.minutes, target: :slack },
  { delay: 1.hour, target: :email }
].freeze
```


### Subscription management

*activity_notification* provides the function for subscription management of notifications and notification email.

#### Configuring subscriptions

Subscription management is disabled as default. You can configure it to enable subscription management in initializer *activity_notification.rb*.

```ruby
config.subscription_enabled = true
```

This makes all target model subscribers. You can also configure them for each target model by *acts_as_target* role like this:

```ruby
class User < ActiveRecord::Base
  # Example using confirmed_at of devise field
  # to decide whether activity_notification manages subscriptions of this user
  acts_as_target email: :email, email_allowed: :confirmed_at, subscription_allowed: :confirmed_at
end
```

If you do not have a subscriptions table in you database, create a migration for subscriptions and migrate the database in your Rails project:

```console
$ bin/rails generate activity_notification:migration CreateSubscriptions -t subscriptions
$ bin/rake db:migrate
```
If you are using a different table name than the default "subscriptions", change the settings in your config/initializers/activity_notification.rb file, e.g, if you use the table name "notifications_subscription" instead:

```
config.subscription_table_name = "notifications_subscriptions"
```

#### Managing subscriptions

Subscriptions are managed by instances of **ActivityNotification::Subscription** model which belongs to *target* and *key* of the notification.
*Subscription#subscribing* manages subscription of notifications.
*true* means the target will receive the notifications with this key.
*false* means the target will not receive these notifications.
*Subscription#subscribing_to_email* manages subscription of notification email.
*true* means the target will receive the notification email with this key including batch notification email with this *batch_key*.
*false* means the target will not receive these notification email.

##### Subscription defaults

As default, all target subscribes to notification and notification email when subscription record does not exist in your database.
You can change this **subscribe_as_default** parameter in initializer *activity_notification.rb*.

```ruby
config.subscribe_as_default = false
```

Then, all target does not subscribe to notification and notification email and will not receive any notifications as default.

As default, email and optional target subscriptions will use the same default subscription value as defined in **subscribe_as_default**.
You can disable them by providing **subscribe_to_email_as_default** or **subscribe_to_optional_targets_as_default** parameter(s) in initializer *activity_notification.rb*.

```ruby
# Enable subscribe as default, but disable it for emails
config.subscribe_as_default = true
config.subscribe_to_email_as_default = false
config.subscribe_to_optional_targets_as_default = true
```

However, if **subscribe_as_default** is not enabled, **subscribe_to_email_as_default** and **subscribe_to_optional_targets_as_default** won't change anything.

##### Creating and updating subscriptions

You can create subscription record from subscription API in your target model like this:

```ruby
# Subscribe 'comment.reply' notifications and notification email
user.create_subscription(key: 'comment.reply')

# Subscribe 'comment.reply' notifications but does not subscribe notification email
user.create_subscription(key: 'comment.reply', subscribing_to_email: false)

# Unsubscribe 'comment.reply' notifications and notification email
user.create_subscription(key: 'comment.reply', subscribing: false)
```

You can also update subscriptions like this:

```ruby
# Subscribe 'comment.reply' notifications and notification email
user.find_or_create_subscription('comment.reply').subscribe

# Unsubscribe 'comment.reply' notifications and notification email
user.find_or_create_subscription('comment.reply').unsubscribe

# Unsubscribe 'comment.reply' notification email
user.find_or_create_subscription('comment.reply').unsubscribe_to_email
```

##### Instance-level subscriptions

A subscription with *notifiable_type* and *notifiable_id* is an instance-level subscription. The target receives notifications of that notifiable instance in addition to the targets configured by *acts_as_notifiable*:

```ruby
# Receive 'comment.default' notifications of comments on this article
user.create_subscription(key: 'comment.default', notifiable_type: 'Article', notifiable_id: article.id)
```

The subscription controllers also accept *notifiable_type* and *notifiable_id* in the request parameters. They create the subscription only for an existing record of a notifiable model, and only when its *instance_subscription_allowed?* method returns true. The method returns false by default, so override it in your notifiable model to allow the targets that can access the record:

```ruby
class Article < ActiveRecord::Base
  acts_as_notifiable :users, targets: ->(article, key) { article.project.members }

  def instance_subscription_allowed?(target, key = nil)
    project.members.include?(target)
  end
end
```

#### Customizing subscriptions

*activity_notification* provides basic controllers and views to manage the subscriptions.

Add subscription routing to *config/routes.rb* for the target (e.g. *:users*):

```ruby
Rails.application.routes.draw do
  subscribed_by :users
end
```

or, you can also configure it with notifications like this:

```ruby
Rails.application.routes.draw do
  notify_to :users, with_subscription: true
end
```

Then, you can access *users/1/subscriptions* and use *[ActivityNotification::SubscriptionsController](/app/controllers/activity_notification/subscriptions_controller.rb)* or *[ActivityNotification::SubscriptionsWithDeviseController](/app/controllers/activity_notification/subscriptions_with_devise_controller.rb)* to manage the subscriptions.

*ActivityNotification::SubscriptionsController* rejects every request unless *config.authorize_target_request* is configured, as *ActivityNotification::NotificationsController* does. Use the *:with_devise* option, or configure *config.authorize_target_request* (see [Authorizing requests without Devise](#authorizing-requests-without-devise)), so that only the target itself can manage its subscriptions.

If you would like to customize subscription controllers or views, you can use generators like notifications:

* Customize subscription controllers

    1. Create your custom controllers using controller generator with a target:

        ```console
        $ bin/rails generate activity_notification:controllers users -c subscriptions subscriptions_with_devise
        ```

    2. Tell the router to use this controller:

        ```ruby
        notify_to :users, with_subscription: { controller: 'users/subscriptions' }
        ```

        With the *:with_devise* option, route to the generated controller with Devise authentication. A route with the *:with_devise* option raises *ActivityNotification::ConfigError* when it reaches a controller without Devise authentication:

        ```ruby
        notify_to :users, with_devise: :users, with_subscription: { controller: 'users/subscriptions_with_devise' }
        ```

* Customize subscription views

    ```console
    $ bin/rails generate activity_notification:views users -v subscriptions
    ```


### REST API backend

*activity_notification* provides REST API backend to operate notifications and subscriptions.

#### Configuring REST API backend

You can configure *activity_notification* routes as REST API backend with **:api_mode** option of *notify_to* method. See [Routes as REST API backend](#routes-as-rest-api-backend) for more details. With *:api_mode* option, *activity_notification* uses *[ActivityNotification::NotificationsApiController](/app/controllers/activity_notification/notifications_api_controller.rb)* instead of *[ActivityNotification::NotificationsController](/app/controllers/activity_notification/notifications_controller.rb)*.

In addition, you can use *:with_subscription* option with *:api_mode* to enable subscription management like this:

```ruby
Rails.application.routes.draw do
  scope :api do
    scope :"v2" do
      notify_to :users, api_mode: true, with_subscription: true
    end
  end
end
```

Then, *activity_notification* uses *[ActivityNotification::SubscriptionsApiController](/app/controllers/activity_notification/subscriptions_api_controller.rb)* instead of *[ActivityNotification::SubscriptionsController](/app/controllers/activity_notification/subscriptions_controller.rb)*, and you can call *activity_notification* REST API as */api/v2/notifications* and */api/v2/subscriptions* from your frontend application.

When you want to use REST API backend integrated with Devise authentication, see [REST API backend with Devise Token Auth](#rest-api-backend-with-devise-token-auth).

You can see [sample single page application](/spec/rails_app/app/javascript/) using [Vue.js](https://vuejs.org) as a part of example Rails application. This sample application works with *activity_notification* REST API backend.

#### Authorizing requests without Devise

The controllers without Devise integration (*NotificationsController*, *SubscriptionsController* and their API controllers) call *config.authorize_target_request* with the controller and the target of the request, and return HTTP 403 unless it returns true. Configure it when you do not use the *:with_devise* option.

With the [authentication generator of Rails](https://guides.rubyonrails.org/security.html#authentication) (*bin/rails generate authentication*), the signed-in user is *Current.user*. The controllers inherit *config.parent_controller* (default *ApplicationController*), so *require_authentication* of the generated *Authentication* concern runs before them:

```ruby
# config/initializers/activity_notification.rb
config.authorize_target_request = ->(controller, target) { Current.user.present? && Current.user == target }
```

With other authentication, compare the target with the signed-in user of your application in the same way, e.g. *->(controller, target) { controller.current_user == target }*.

The controllers reject every request when it is not configured. If your application already authorizes these requests in another way, such as in *config.parent_controller*, configure it to return true explicitly, e.g. *->(controller, target) { true }*. The controllers set the target after the callbacks of *config.parent_controller*, so those callbacks run before the target is loaded and cannot read *@target*.

##### Using the signed-in target as the default target

Configure *config.current_target_for_request* and **:default_routes** routing option to create routes like */notifications* instead of */users/1/notifications* without Devise integration:

```ruby
# config/initializers/activity_notification.rb
config.authorize_target_request   = ->(controller, target) { Current.user.present? && Current.user == target }
config.current_target_for_request = ->(controller, target_class) { Current.user }
```

```ruby
# config/routes.rb
Rails.application.routes.draw do
  notify_to :users, default_routes: true, with_subscription: true
end
```

*config.current_target_for_request* is called with the controller and the target class when the request has no target_id parameters. It returns the signed-in target, or nil when no target is signed in. The controllers return HTTP 403 when it does not return an instance of the target class, and authorize the request with *config.authorize_target_request* also for the signed-in target. Return the target associated with the signed-in user for other target classes, e.g. *->(controller, target_class) { target_class == Admin ? Current.user&.admin : Current.user }*. Use **:routing_scope** option with scope for multiple target types, as [simple default routes with Devise](#configuring-simple-default-routes).

#### Securing the REST API

The REST API endpoints do not authenticate requests on their own. Authenticating requests and authorizing access to a target's notifications and subscriptions is the responsibility of your application. The recommended way is to use the *:with_devise* option so that only the authenticated resource can access its own records, or to configure *config.authorize_target_request* (see [Authorizing requests without Devise](#authorizing-requests-without-devise)). See [REST API backend with Devise Token Auth](#rest-api-backend-with-devise-token-auth) for the setup. The controllers shipped for *:with_devise* return HTTP 403 for a target that does not belong to the authenticated resource.

Notification and subscription responses embed the associated records (target, notifiable, notifier, group, group members and subscription target). *config.restrict_api_response_fields* (default true) restricts every embedded associated record to its *id* and *printable_\** method values instead of all columns, so that the responses do not expose columns such as authentication identifiers of your user model. It also applies to the notifications that the Action Cable API channel broadcasts, and removes the stored copies of associated records (*stored_target*, *stored_notifier* and so on) with *config.store_with_associated_records*. Set it false to embed all columns:

```ruby
ActivityNotification.configure do |config|
  config.restrict_api_response_fields = false
end
```

Each notification embeds the latest group members up to *config.api_group_members_limit* (default 10) in the REST API and the Action Cable API channel. Set nil to embed all group members.

If you need finer control over the response shape, override the serialization options in your own API controllers instead. *ActivityNotification::NotificationsApiController#notification_json_options* and *ActivityNotification::SubscriptionsApiController#subscription_json_include_option* are protected methods that you can override to return only the fields your frontend consumes.

#### API reference as OpenAPI Specification

*activity_notification* provides API reference as [OpenAPI Specification](https://github.com/OAI/OpenAPI-Specification).

Public API reference is also hosted in [SwaggerHub](https://swagger.io/tools/swaggerhub/) here: **https://app.swaggerhub.com/apis-docs/simukappu/activity-notification/**

The OpenAPI document is shipped in the gem as *[lib/activity_notification/openapi.json](/lib/activity_notification/openapi.json)*. You can also publish it in your own application using *[ActivityNotification::ApidocsController](/app/controllers/activity_notification/apidocs_controller.rb)* like this:

```ruby
Rails.application.routes.draw do
  scope :api do
    scope :"v2" do
      resources :apidocs, only: [:index], controller: 'activity_notification/apidocs'
    end
  end
end
```

You can use [Swagger UI](https://swagger.io/tools/swagger-ui/) with this OpenAPI Specification to visualize and interact with *activity_notification* API’s resources.


### Integration with Devise

*activity_notification* supports to integrate with devise authentication.

#### Configuring integration with Devise authentication

Add **:with_devise** option in notification routing to *config/routes.rb* for the target:

```ruby
Rails.application.routes.draw do
  devise_for :users
  # Integrated with Devise
  notify_to :users, with_devise: :users
end
```

Then *activity_notification* will use *[ActivityNotification::NotificationsWithDeviseController](/app/controllers/activity_notification/notifications_with_devise_controller.rb)* as a notifications controller. The controller actions automatically call *authenticate_user!* and the user will be restricted to access and operate own notifications only, not others'.

*Hint*: HTTP 403 Forbidden will be returned for unauthorized notifications.

#### Using different model as target

You can also use different model from Devise resource as a target. When you will add this to *config/routes.rb*:

```ruby
Rails.application.routes.draw do
  devise_for :users
  # Integrated with Devise for different model
  notify_to :admins, with_devise: :users
end
```

and add **:devise_resource** option to *acts_as_target* in the target model:

```ruby
class Admin < ActiveRecord::Base
  belongs_to :user
  acts_as_target devise_resource: :user
end
```

*activity_notification* will authenticate *:admins* notifications with devise authentication for *:users*.
In this example, *activity_notification* will confirm *admin* belonging to authenticated *user* by Devise.

#### Configuring simple default routes

You can configure simple default routes for authenticated users, like */notifications* instead of */users/1/notifications*. Use **:devise_default_routes** option like this:

```ruby
Rails.application.routes.draw do
  devise_for :users
  notify_to :users, with_devise: :users, devise_default_routes: true
end
```

If you use multiple notification targets with Devise, you can also use this option with scope like this:

```ruby
Rails.application.routes.draw do
  devise_for :users
  # Integrated with Devise for different model, and use with scope
  scope :admins, as: :admins do
    notify_to :admins, with_devise: :users, devise_default_routes: true, routing_scope: :admins
  end
end
```

Then, you can access */admins/notifications* instead of */admins/1/notifications*.

#### REST API backend with Devise Token Auth

We can also integrate [REST API backend](#rest-api-backend) with [Devise Token Auth](https://github.com/lynndylanhurley/devise_token_auth).
Use **:with_devise** option with **:api_mode** option *config/routes.rb* for the target like this:

```ruby
Rails.application.routes.draw do
  devise_for :users
  # Configure authentication API with Devise Token Auth
  namespace :api do
    scope :"v2" do
      mount_devise_token_auth_for 'User', at: 'auth'
    end
  end
  # Integrated with Devise Token Auth
  scope :api do
    scope :"v2" do
      notify_to :users, api_mode: true, with_devise: :users, with_subscription: true
    end
  end
end
```

You can also configure it as simple default routes and with different model from Devise resource as a target:

```ruby
Rails.application.routes.draw do
  devise_for :users
  # Configure authentication API with Devise Token Auth
  namespace :api do
    scope :"v2" do
      mount_devise_token_auth_for 'User', at: 'auth'
    end
  end
  # Integrated with Devise Token Auth as simple default routes and with different model from Devise resource as a target
  scope :api do
    scope :"v2" do
      scope :admins, as: :admins do
        notify_to :admins, api_mode: true, with_devise: :users, devise_default_routes: true, with_subscription: true
      end
    end
  end
end
```

Then *activity_notification* will use *[ActivityNotification::NotificationsApiWithDeviseController](/app/controllers/activity_notification/notifications_api_with_devise_controller.rb)* as a notifications controller. The controller actions automatically call *authenticate_user!* and the user will be restricted to access and operate own notifications only, not others'.

##### Configuring Devise Token Auth

At first, you have to set up [Devise Token Auth configuration](https://devise-token-auth.gitbook.io/devise-token-auth/config). You also have to configure your target model like this:

```ruby
class User < ActiveRecord::Base
  devise :database_authenticatable, :confirmable
  include DeviseTokenAuth::Concerns::User
  acts_as_target
end
```

##### Using REST API backend with Devise Token Auth

To sign in and get *access-token* from Devise Token Auth, call *sign_in* API which you configured by *mount_devise_token_auth_for* method:

```console
$ curl -X POST -H "Content-Type: application/json" -D - -d '{"email": "ichiro@example.com","password": "changeit"}' https://localhost:3000/api/v2/auth/sign_in


HTTP/1.1 200 OK
...
Content-Type: application/json; charset=utf-8
access-token: ZiDvw8vJGtbESy5Qpw32Kw
token-type: Bearer
client: W0NkGrTS88xeOx4VDOS-Xg
expiry: 1576387310
uid: ichiro@example.com
...

{
  "data": {
    "id": 1,
    "email": "ichiro@example.com",
    "provider": "email",
    "uid": "ichiro@example.com",
    "name": "Ichiro"
  }
}
```

Then, call *activity_notification* API with returned *access-token*, *client* and *uid* as HTTP headers:

```console
$ curl -X GET -H "Content-Type: application/json" -H "access-token: ZiDvw8vJGtbESy5Qpw32Kw" -H "client: W0NkGrTS88xeOx4VDOS-Xg" -H "uid: ichiro@example.com" -D - https://localhost:3000/api/v2/notifications

HTTP/1.1 200 OK
...

{
  "count": 7,
  "notifications": [
    ...
  ]
}
```

Without valid *access-token*, API returns *401 Unauthorized*:

```console
$ curl -X GET -H "Content-Type: application/json" -D - https://localhost:3000/api/v2/notifications

HTTP/1.1 401 Unauthorized
...

{
  "errors": [
    "You need to sign in or sign up before continuing."
  ]
}
```

When you request restricted resources of unauthorized targets, *activity_notification* API returns *403 Forbidden*:

```console
$ curl -X GET -H "Content-Type: application/json" -H "access-token: ZiDvw8vJGtbESy5Qpw32Kw" -H "client: W0NkGrTS88xeOx4VDOS-Xg" -H "uid: ichiro@example.com" -D - https://localhost:3000/api/v2/notifications/1

HTTP/1.1 403 Forbidden
...

{
  "gem": "activity_notification",
  "error": {
    "code": 403,
    "message": "Forbidden because of invalid parameter",
    "type": "Wrong target is specified"
  }
}
```

See [Devise Token Auth documents](https://devise-token-auth.gitbook.io/devise-token-auth/) for more details.


### Push notification with Action Cable

*activity_notification* supports push notification with Action Cable by WebSocket.
*activity_notification* only provides Action Cable channels implementation, does not connections.
You can use default implementation in Rails or your custom `ApplicationCable::Connection` for Action Cable connections.

#### Enabling broadcasting notifications to channels

Broadcasting notifications to Action Cable channels is provided as [optional notification targets implementation](#action-cable-channels-as-optional-target).
This optional targets is disabled as default. You can configure it to enable Action Cable broadcasting in initializer *activity_notification.rb*.

```ruby
# Enable Action Cable broadcasting as HTML view
config.action_cable_enabled = true
# Enable Action Cable API broadcasting as formatted JSON
config.action_cable_api_enabled = true
```

You can also configure them for each model by *acts_as roles* like these:

```ruby
class User < ActiveRecord::Base
  # Allow Action Cable broadcasting
  acts_as_target action_cable_allowed: true
end
```

```ruby
class Comment < ActiveRecord::Base
  belongs_to :article
  belongs_to :user

  acts_as_notifiable :users,
    targets: ->(comment, key) {
      ([comment.article.user] + comment.article.reload.commented_users.to_a - [comment.user]).uniq
    },
    # Allow Action Cable broadcasting as HTML view
    action_cable_allowed: true,
    # Enable Action Cable API broadcasting as formatted JSON
    action_cable_api_allowed: true
end
```

Then, *activity_notification* will broadcast configured notifications to target channels by *[ActivityNotification::OptionalTarget::ActionCableChannel](/lib/activity_notification/optional_targets/action_cable_channel.rb)* and/or *[ActivityNotification::OptionalTarget::ActionCableApiChannel](/lib/activity_notification/optional_targets/action_cable_api_channel.rb)* as optional targets.

#### Subscribing notifications from channels

*activity_notification* provides *[ActivityNotification::NotificationChannel](/app/channels/activity_notification/notification_channel.rb)* and *[ActivityNotification::NotificationApiChannel](/app/channels/activity_notification/notification_api_channel.rb)* to subscribe broadcasted notifications with Action Cable.

These channels do not authenticate subscribers by themselves, and reject every subscription unless *config.authorize_target_subscription* is configured. Authenticate subscribers with [Devise integration](#subscribing-notifications-with-devise-authentication) by *config.action_cable_with_devise* or *action_cable_with_devise* option of *acts_as_target*, or authorize them with *config.authorize_target_subscription*. Rejecting unauthenticated connections in your *ApplicationCable::Connection* is not enough, since an authenticated user could still subscribe to the notifications of other targets.

*config.authorize_target_subscription* is called with the channel and the target, and the subscription is rejected unless it returns true. The recommended way is to identify the signed-in user in your *ApplicationCable::Connection*, and to authorize subscriptions with the identifier. The [authentication generator of Rails](https://guides.rubyonrails.org/security.html#authentication) creates a connection identified by *current_user*:

```ruby
# app/channels/application_cable/connection.rb (created by bin/rails generate authentication)
module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      set_current_user || reject_unauthorized_connection
    end

    private
      def set_current_user
        if session = Session.find_by(id: cookies.signed[:session_id])
          self.current_user = session.user
        end
      end
  end
end
```

With Devise, identify the user with Warden of the connection, so that the callbacks of Devise and its extensions also apply to the connection:

```ruby
# app/channels/application_cable/connection.rb
module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = env['warden'].user(:user) || reject_unauthorized_connection
    end
  end
end
```

Then, authorize subscriptions with the identifier:

```ruby
# config/initializers/activity_notification.rb
config.authorize_target_subscription = ->(channel, target) { channel.connection.current_user == target }
```

You can also configure *config.current_target_for_subscription* to subscribe to the notifications of the signed-in target without *target_id* parameter. It is called with the channel and the target class when the subscription has no target_id parameters, and the subscription is rejected when it does not return an instance of the target class. The subscription is also authorized with *config.authorize_target_subscription*:

```ruby
# config/initializers/activity_notification.rb
config.current_target_for_subscription = ->(channel, target_class) { channel.connection.current_user }
```

```js
App.activity_notification = App.cable.subscriptions.create(
  { channel: "ActivityNotification::NotificationChannel", target_type: "users" },
  {
    // ...
  }
);
```

The channels also reject subscriptions for targets that do not allow Action Cable broadcasting by *config.action_cable_enabled*, *config.action_cable_api_enabled* or *action_cable_allowed* option of *acts_as_target*. If you do not use the channels at all, you can also reject their subscriptions with a parent channel configured by *config.parent_channel*, for example:

```ruby
class ApplicationCable::NotificationParentChannel < ActionCable::Channel::Base
  # activity_notification channels are not used in this application
  before_subscribe { reject }
end
```

You can simply create subscriptions for the specified target in your view like this:

```js
<script type="text/javascript" src="https://cdnjs.cloudflare.com/ajax/libs/push.js/1.0.9/push.min.js" integrity="sha512-eiqtDDb4GUVCSqOSOTz/s/eiU4B31GrdSb17aPAA4Lv/Cjc8o+hnDvuNkgXhSI5yHuDvYkuojMaQmrB5JB31XQ==" crossorigin="anonymous" referrerpolicy="no-referrer"></script>
<script>
  App.activity_notification = App.cable.subscriptions.create(
    {
      channel: "ActivityNotification::NotificationChannel",
      target_type: "<%= @target.to_class_name %>", target_id: "<%= @target.id %>"
    },
    {
      connected: function() {
        // Connected
      },
      disconnected: function() {
        // Disconnected
      },
      rejected: function() {
        // Rejected
      },
      received: function(notification) {
        // Display notification

        // Push notification using Web Notification API by Push.js
        Push.create('ActivityNotification', {
          body: notification.text,
          timeout: 5000,
          onClick: function () {
            location.href = notification.notifiable_path;
            this.close();
          }
        });
      }
    }
  );
</script>
```

or create subscriptions in your single page application with API channels like this:

```js
// Vue.js implementation with a small Action Cable plugin (see spec/rails_app/app/javascript/plugins/action-cable.js)
export default {
  // ...
  mounted () {
    this.subscribeActionCable();
  },
  channels: {
    'ActivityNotification::NotificationApiChannel': {
      connected() {
        // Connected
      },
      disconnected() {
        // Disconnected
      },
      rejected() {
        // Rejected
      },
      received(data) {
        this.notify(data);
      }
    }
  },
  methods: {
    subscribeActionCable () {
      this.$cable.subscribe({
        channel: 'ActivityNotification::NotificationApiChannel',
        target_type: this.target_type, target_id: this.target_id
      });
    },
    notify (data) {
      // Display notification

      // Push notification using Web Notification API by Push.js
      Push.create('ActivityNotification', {
        body: data.notification.text,
        timeout: 5000,
        onClick: function () {
          location.href = data.notification.notifiable_path;
          this.close();
        }
      });
    }
  }
}
```

Then, *activity_notification* will push desktop notification using Web Notification API.

#### Subscribing notifications with Devise authentication

To use Devise integration, enable subscribing notifications with Devise authentication in initializer *activity_notification.rb*.

```ruby
config.action_cable_with_devise = true
```

You can also configure them for each target model by *acts_as_target* like this:

```ruby
class User < ActiveRecord::Base
  acts_as_target action_cable_allowed: true,
    # Allow Action Cable broadcasting and enable subscribing notifications with Devise authentication
    action_cable_with_devise: true
end
```

When you set *action_cable_with_devise* option to *true*, *ActivityNotification::NotificationChannel* will reject your subscription requests for the target type.

*activity_notification* also provides *[ActivityNotification::NotificationWithDeviseChannel](/app/channels/activity_notification/notification_with_devise_channel.rb)* to create subscriptions integrated with Devise authentication.
You can simply use *ActivityNotification::NotificationWithDeviseChannel* instead of *ActivityNotification::NotificationChannel*:

```js
App.activity_notification = App.cable.subscriptions.create(
  {
    channel: "ActivityNotification::NotificationWithDeviseChannel",
    target_type: "<%= @target.to_class_name %>", target_id: "<%= @target.id %>"
  },
  {
    // ...
  }
);
```

You can also create these subscriptions with *devise_type* parameter instead of *target_id* parameter like this:

```js
App.activity_notification = App.cable.subscriptions.create(
  {
    channel: "ActivityNotification::NotificationWithDeviseChannel",
    target_type: "users", devise_type: "users"
  },
  {
    // ...
  }
);
```

*ActivityNotification::NotificationWithDeviseChannel* authenticates subscribers with Warden of the Action Cable connection, as *current_user* of Devise does for each request. If the user has not signed in, the subscription request will be rejected. If the user has signed in as unauthorized user, the subscription request will be also rejected. It works with any session store, and the callbacks of Warden, Devise and its extensions, such as *:timeoutable*, two-factor authentication and session limits, also apply to the subscriptions.

Warden is available on the connection when the Action Cable server is mounted in your Rails application, as Rails does by default. A standalone Action Cable server does not run Warden middleware, and *ActivityNotification::NotificationWithDeviseChannel* rejects every subscription there. Identify users in your *ApplicationCable::Connection* and authorize subscriptions with *config.authorize_target_subscription* instead (see [Subscribing notifications from channels](#subscribing-notifications-from-channels)).

In addition, you can use `Target#notification_action_cable_channel_class_name` method to select channel class depending on your *action_cable_with_devise* configuration for the target.

```js
App.activity_notification = App.cable.subscriptions.create(
  {
    channel: "<%= @target.notification_action_cable_channel_class_name %>",
    target_type: "<%= @target.to_class_name %>", target_id: "<%= @target.id %>"
  },
  {
    // ...
  }
);
```

This script is also implemented in [default notifications index view](/app/views/activity_notification/notifications/default/index.html.erb) of *activity_notification*.

#### Subscribing notifications API with Devise Token Auth

To use Devise Token Auth integration, also enable subscribing notifications with Devise authentication in initializer *activity_notification.rb*.

```ruby
config.action_cable_with_devise = true
```

You can also configure them for each target model by *acts_as_target* like this:

```ruby
class User < ActiveRecord::Base
  acts_as_target action_cable_api_allowed: true,
    # Allow Action Cable broadcasting and enable subscribing notifications API with Devise Token Auth
    action_cable_with_devise: true
end
```

When you set *action_cable_with_devise* option to *true*, *ActivityNotification::NotificationApiChannel* will reject your subscription requests for the target type.

*activity_notification* also provides *[ActivityNotification::NotificationApiWithDeviseChannel](/app/channels/activity_notification/notification_api_with_devise_channel.rb)* to create subscriptions integrated with Devise Token Auth.
You can simply use *ActivityNotification::NotificationApiWithDeviseChannel* instead of *ActivityNotification::NotificationApiChannel*. Note that you have to pass authenticated token by Devise Token Auth in subscription requests like this:

```js
export default {
  // ...
  channels: {
    'ActivityNotification::NotificationApiWithDeviseChannel': {
      // ...
    }
  },
  methods: {
    subscribeActionCable () {
      this.$cable.subscribe({
        channel: 'ActivityNotification::NotificationApiWithDeviseChannel',
        target_type: this.target_type, target_id: this.target_id,
        'access-token': this.authHeaders['access-token'],
        'client': this.authHeaders['client'],
        'uid': this.authHeaders['uid']
      });
    }
  }
}
```

You can also create these subscriptions with *devise_type* parameter instead of *target_id* parameter like this:

```js
export default {
  // ...
  methods: {
    subscribeActionCable () {
      this.$cable.subscribe({
        channel: 'ActivityNotification::NotificationApiWithDeviseChannel',
        target_type: "users", devise_type: "users",
        'access-token': this.authHeaders['access-token'],
        'client': this.authHeaders['client'],
        'uid': this.authHeaders['uid']
      });
    }
  }
}
```

*ActivityNotification::NotificationApiWithDeviseChannel* will confirm subscription requests from authenticated token by Devise Token Auth. If the token is invalid, the subscription request will be rejected. If the token of unauthorized user is passed, the subscription request will be also rejected.

The channel checks the token again every *config.action_cable_reauthentication_interval* seconds (default 300), and stops streaming when it is no longer valid, e.g. after the token expires or the user signs out. Set nil to check the token only when the client subscribes:

```ruby
config.action_cable_reauthentication_interval = nil
```

It also applies to *NotificationWithDeviseChannel*, which checks the session again. Note that a subscription to *NotificationApiWithDeviseChannel* stops streaming when the token is changed, e.g. with *change_headers_on_each_request* option of Devise Token Auth, so subscribe again with the new token in your client. Closing the Action Cable connection on sign-out in your client, and disconnecting the connections of a user when you revoke the tokens of the user, e.g. with *ActionCable.server.remote_connections.where(...).disconnect*, also stop streaming immediately.

This script is also implemented in [notifications index in sample single page application](/spec/rails_app/app/javascript/components/notifications/Index.vue).

#### Subscription management of Action Cable channels
Since broadcasting notifications to Action Cable channels is provided as [optional notification targets implementation](#action-cable-channels-as-optional-target), you can manage subscriptions as *:action_cable_channel* and *:action_cable_api_channel* optional target. See [subscription management of optional targets](#subscription-management-of-optional-targets) for more details.


### Optional notification targets

*activity_notification* supports configurable optional notification targets like Amazon SNS, Slack, SMS and so on.

#### Configuring optional targets

*activity_notification* provides default optional target implementation for Amazon SNS and Slack.
You can develop any optional target classes which extends *ActivityNotification::OptionalTarget::Base*, and configure them to notifiable model by *acts_as_notifiable* like this:

```ruby
class Comment < ActiveRecord::Base
  belongs_to :article
  belongs_to :user

  require 'activity_notification/optional_targets/amazon_sns'
  require 'activity_notification/optional_targets/slack'
  require 'custom_optional_targets/console_output'
  acts_as_notifiable :admins, targets: [Admin.first].compact,
    notifiable_path: :article_notifiable_path,
    # Set optional target implementation class and initializing parameters
    optional_targets: {
      ActivityNotification::OptionalTarget::AmazonSNS => { topic_arn: 'arn:aws:sns:XXXXX:XXXXXXXXXXXX:XXXXX' },
      ActivityNotification::OptionalTarget::Slack  => {
        webhook_url: 'https://hooks.slack.com/services/XXXXXXXXX/XXXXXXXXX/XXXXXXXXXXXXXXXXXXXXXXXX',
        slack_name: :slack_name, channel: 'activity_notification', username: 'ActivityNotification', icon_emoji: ":ghost:"
      },
      CustomOptionalTarget::ConsoleOutput => {}
    }

  def article_notifiable_path
    article_path(article)
  end
end
```

Write *require* statement for optional target implementation classes and set them with initializing parameters to *acts_as_notifiable*.
*activity_notification* will publish all notifications of those targets and notifiables to optional targets.

#### Customizing message format

Optional targets prepare publishing messages from notification instance using view template like rendering notifications.
As default, all optional targets use *app/views/activity_notification/optional_targets/default/base/_default.text.erb*.
You can customize this template by creating *app/views/activity_notification/optional_targets/<target_class_name>/<optional_target_class_name>/<notification_key>.text.(|erb|haml|slim|something_else)*.
For example, if you have a notification for *:users* target with *:key* set to *"notification.comment.reply"* and *ActivityNotification::OptionalTarget::AmazonSNS* optional target is configured, the gem will look for a partial in *app/views/activity_notification/optional_targets/users/amazon_sns/comment/_reply.text.erb*.
The gem will also look for templates whose *<target_class_name>* is *default*, *<optional_target_class_name>* is *base* and *<notification_key>* is *default*, which means *app/views/activity_notification/optional_targets/users/amazon_sns/_default.text.erb*, *app/views/activity_notification/optional_targets/users/base/_default.text.erb*, *app/views/activity_notification/optional_targets/default/amazon_sns/_default.text.erb* and *app/views/activity_notification/optional_targets/default/base/_default.text.erb*.

#### Action Cable channels as optional target

*activity_notification* provides **ActivityNotification::OptionalTarget::ActionCableChannel** and **ActivityNotification::OptionalTarget::ActionCableApiChannel** as default optional target implementation to broadcast notifications to Action Cable channels.

Simply write `require 'activity_notification/optional_targets/action_cable_channel'` or `require 'activity_notification/optional_targets/action_cable_api_channel'` statement in your notifiable model and set *ActivityNotification::OptionalTarget::ActionCableChannel* or *ActivityNotification::OptionalTarget::ActionCableApiChannel* to *acts_as_notifiable* with initializing parameters. If you don't specify initializing parameters *ActivityNotification::OptionalTarget::ActionCableChannel* and *ActivityNotification::OptionalTarget::ActionCableApiChannel* uses configuration in *ActivityNotification.config*.

```ruby
# Set Action Cable broadcasting as HTML view using optional target
class Comment < ActiveRecord::Base
  require 'activity_notification/optional_targets/action_cable_channel'
  acts_as_notifiable :admins, targets: [Admin.first].compact,
    optional_targets: {
      ActivityNotification::OptionalTarget::ActionCableChannel => { channel_prefix: 'admin_notification' }
    }
end
```

```ruby
# Set Action Cable API broadcasting as formatted JSON using optional target
class Comment < ActiveRecord::Base
  require 'activity_notification/optional_targets/action_cable_api_channel'
  acts_as_notifiable :admins, targets: [Admin.first].compact,
    optional_targets: {
      ActivityNotification::OptionalTarget::ActionCableApiChannel => { channel_prefix: 'admin_notification_api' }
    }
end
```

#### Amazon SNS as optional target

*activity_notification* provides **ActivityNotification::OptionalTarget::AmazonSNS** as default optional target implementation for Amazon SNS.

First, add **aws-sdk** or **aws-sdk-sns** (>= AWS SDK for Ruby v3) gem to your Gemfile and set AWS Credentials for SDK (See [Configuring the AWS SDK for Ruby](https://docs.aws.amazon.com/sdk-for-ruby/v3/developer-guide/setup-config.html)).

```ruby
gem 'aws-sdk', '~> 2'
# --- or ---
gem 'aws-sdk-sns', '~> 1'
```

```ruby
require 'aws-sdk'
# --- or ---
require 'aws-sdk-sns'

Aws.config.update(
  region: 'your_region',
  credentials: Aws::Credentials.new('your_access_key_id', 'your_secret_access_key')
)
```

Then, write `require 'activity_notification/optional_targets/amazon_sns'` statement in your notifiable model and set *ActivityNotification::OptionalTarget::AmazonSNS* to *acts_as_notifiable* with *:topic_arn*, *:target_arn* or *:phone_number* initializing parameters.
Any other options for `Aws::SNS::Client.new` are available as initializing parameters. See [API Reference of Class: Aws::SNS::Client](http://docs.aws.amazon.com/sdk-for-ruby/v3/api/Aws/SNS/Client.html) for more details.

```ruby
class Comment < ActiveRecord::Base
  require 'activity_notification/optional_targets/amazon_sns'
  acts_as_notifiable :admins, targets: [Admin.first].compact,
    optional_targets: {
      ActivityNotification::OptionalTarget::AmazonSNS => { topic_arn: 'arn:aws:sns:XXXXX:XXXXXXXXXXXX:XXXXX' }
    }
end
```

#### Slack as optional target

*activity_notification* provides **ActivityNotification::OptionalTarget::Slack** as default optional target implementation for Slack.

First, add **slack-notifier** gem to your Gemfile and create Incoming WebHooks in Slack (See [Incoming WebHooks](https://wemakejp.slack.com/apps/A0F7XDUAZ-incoming-webhooks)).

```ruby
gem 'slack-notifier'
```

Then, write `require 'activity_notification/optional_targets/slack'` statement in your notifiable model and set *ActivityNotification::OptionalTarget::Slack* to *acts_as_notifiable* with *:webhook_url* and *:target_username* initializing parameters. *:webhook_url* is created WebHook URL and required, *:target_username* is target's slack username as String value, symbol method name or lambda function and is optional.
Any other options for `Slack::Notifier.new` are available as initializing parameters. See [Github slack-notifier](https://github.com/stevenosloan/slack-notifier) and [API Reference of Class: Slack::Notifier](http://www.rubydoc.info/gems/slack-notifier/1.5.1/Slack/Notifier) for more details.

```ruby
class Comment < ActiveRecord::Base
  require 'activity_notification/optional_targets/slack'
  acts_as_notifiable :admins, targets: [Admin.first].compact,
    optional_targets: {
      ActivityNotification::OptionalTarget::Slack  => {
        webhook_url: 'https://hooks.slack.com/services/XXXXXXXXX/XXXXXXXXX/XXXXXXXXXXXXXXXXXXXXXXXX',
        target_username: :slack_username, channel: 'activity_notification', username: 'ActivityNotification', icon_emoji: ":ghost:"
      }
    }
end
```

#### Developing custom optional targets

You can develop any custom optional targets.
Custom optional target class must extend **ActivityNotification::OptionalTarget::Base** and override **initialize_target** and **notify** method.
You can use **render_notification_message** method to prepare message from notification instance using view template.

For example, create *lib/custom_optional_targets/amazon_sns.rb* as follows:

```ruby
module CustomOptionalTarget
  # Custom optional target implementation for mobile push notification or SMS using Amazon SNS.
  class AmazonSNS < ActivityNotification::OptionalTarget::Base
    require 'aws-sdk'

    # Initialize method to prepare Aws::SNS::Client
    def initialize_target(options = {})
      @topic_arn    = options.delete(:topic_arn)
      @target_arn   = options.delete(:target_arn)
      @phone_number = options.delete(:phone_number)
      @sns_client = Aws::SNS::Client.new(options)
    end

    # Publishes notification message to Amazon SNS
    def notify(notification, options = {})
      @sns_client.publish(
        topic_arn:    notification.target.resolve_value(options.delete(:topic_arn) || @topic_arn),
        target_arn:   notification.target.resolve_value(options.delete(:target_arn) || @target_arn),
        phone_number: notification.target.resolve_value(options.delete(:phone_number) || @phone_number),
        message: render_notification_message(notification, options)
      )
    end
  end
end
```

Then, you can configure them to notifiable model by *acts_as_notifiable* like this:

```ruby
class Comment < ActiveRecord::Base
  require 'custom_optional_targets/amazon_sns'
  acts_as_notifiable :admins, targets: [Admin.first].compact,
    optional_targets: {
      CustomOptionalTarget::AmazonSNS => { topic_arn: 'arn:aws:sns:XXXXX:XXXXXXXXXXXX:XXXXX' }
    }
end
```

*acts_as_notifiable* creates optional target instances and calls *initialize_target* method with initializing parameters.

#### Subscription management of optional targets

*ActivityNotification::Subscription* model provides API to subscribe and unsubscribe optional notification targets. Call these methods with optional target name like this:

```ruby
# Subscribe Action Cable channel for 'comment.reply' notifications
user.find_or_create_subscription('comment.reply').subscribe_to_optional_target(:action_cable_channel)

# Subscribe Action Cable API channel for 'comment.reply' notifications
user.find_or_create_subscription('comment.reply').subscribe_to_optional_target(:action_cable_api_channel)

# Unsubscribe Slack notification for 'comment.reply' notifications
user.find_or_create_subscription('comment.reply').unsubscribe_to_optional_target(:slack)
```

You can also manage subscriptions of optional targets by subscriptions REST API. See [REST API backend](#rest-api-backend) for more details.

