# Development Roadmap (post v2.7.6)

## Direction

*activity_notification* provides model-driven notifications for Ruby on Rails. Each notification stays connected to the application records it describes: the activity, its actors, and the people who need to know about it. This design does not change. The same abstractions also apply to business workflows, background jobs, and AI agent tasks:

| Concept | Example in asynchronous and AI workflows |
| --- | --- |
| `notifiable` | An application record such as `AgentRun`, `Report` or `ApprovalRequest` |
| `notifier` | The agent or service account, as a Rails model, or a human |
| `target` | The requester, the approver, or project members |
| `key` | `agent_run.completed`, `agent_run.failed`, `approval_request.pending` |
| `group` | A task, a project, or a workflow |
| `notifiable_path` | The result, the generated artifact, or the approval page |

The application records remain the source of truth for the state of agents and workflows. The gem delivers notifications about them to people, and lets people and their assistants read those notifications. The gem does not add AI-specific models, run agents or workflows, or execute approvals. Optional integrations with LLMs, such as summarizing notifications for a target, can be considered where they fit notifications.

v3.0.0 is not planned. All breaking changes go into v2.8.0.

## v2.8.0

v2.8.0 is released as a release candidate first, and the stable release follows after at least two to three weeks of feedback. The upgrade guide separates breaking changes that need action from new features that you configure only when you use them.

### Breaking changes

#### Secure by default

See [Upcoming Changes in v2.8.0](/docs/Upgrade-to-2.8.md).

- The controllers and channels without Devise integration reject requests and subscriptions unless `config.authorize_target_request` and `config.authorize_target_subscription` are configured
- The controllers set the target after the callbacks of `config.parent_controller`
- The Action Cable channels reject subscriptions for targets that do not allow Action Cable broadcasting
- `config.restrict_api_response_fields` defaults to true, and `config.api_group_members_limit` gets a default value
- The subscription controllers reject instance-level subscriptions unless the notifiable defines `instance_subscription_allowed?`
- `config.action_cable_reauthentication_interval` gets a default value
- `config.enabled = false` and unsafe `config.composite_key_delimiter` with Dynamoid raise `ActivityNotification::ConfigError`

#### Authentication with Devise integration

- The Action Cable channels with Devise integration authenticate subscribers with Warden of the connection instead of decoding the session cookie. They work with any session store, and run the callbacks of Warden, Devise and its extensions, such as two-factor authentication and session limits
- The channels reject subscriptions when Warden is not available, such as on a standalone Action Cable server

#### Fewer runtime dependencies

After v2.8.0, `railties` is the only runtime dependency.

- Remove `jquery-rails`. Rails 7 and later do not include jQuery by default, so rewrite the JavaScript of the bundled views without jQuery
- Remove `swagger-blocks`. Ship the OpenAPI document of the REST API as a static file that the API docs endpoint serves, and keep it checked against the API responses in the tests
- Remove `i18n`, which `activesupport` already requires

### New features (opt-in)

#### Authentication without Devise

- Devise and Devise Token Auth integration stays. Other authentication, such as the authentication generator of Rails 8, works with `config.authorize_target_request` and `config.authorize_target_subscription`
- Document the authentication generator of Rails 8, and the identifiers of the Action Cable connection as the recommended way to authorize subscriptions
- Add `config.current_target_for_request`, `config.current_target_for_subscription` and the `default_routes` routing option, so that the controllers and channels without Devise integration can use the signed-in target as the default target

#### Stop conditions of cascading notifications

- Cascading notifications stop when the notification is opened. For approval requests, opening the notification does not resolve the request
- Add an option to stop a cascade by the state of the notifiable, given as a method name of the notifiable (e.g. `stop_if: :resolved?`). Check it with the latest state of the notifiable before each step
- Add an option to continue a cascade after the notification is opened
- The current behavior stays the default

#### Idempotent notifications and progress updates

- Background jobs and external agents can retry, resume, or deliver the same event more than once
- Add an event key to notifications, so that the same event does not create duplicate notifications for the same target
- Add a way to update the parameters of a notification and broadcast it again for progress updates, without overwriting a newer state with an older event
- Store the event key in a new nullable column with a unique index, with a migration generator. The feature is disabled until the column exists
- Support ActiveRecord, Mongoid and Dynamoid. Delivery to external channels is not exactly-once

#### Example application and README

- Add examples of report generation (completed and failed) and approval requests to the example application, without calling LLMs
- Rewrite the beginning of README around model-driven notifications and use cases: social activity, business workflows, background jobs and AI agent tasks

#### External agents

- Add an example of reflecting signed webhooks from external agents to application records and notifying with event keys. A generic API to create notifications is not planned
- Document how AI assistants can read and manage notifications through the REST API and the OpenAPI reference, with scoped tokens and `config.restrict_api_response_fields`, and why notification content must be treated as untrusted input

#### Turbo Streams

- Add Turbo Streams broadcasting as an optional target, alongside the current Action Cable channels

#### Batched notifications for large target sets

- `notify_later` serializes all targets into a single job
- Split very large target sets (10,000+) into chunked jobs

## Not tied to v2.8.0

- Support Rails 8.2 when it is released, in v2.7.x if it comes before v2.8.0
- Add documentation for coding agents that integrate the gem into applications, such as llms.txt, with secure configuration

## Later

- Document soft delete integration for notifiables with `paranoia` or `discard` (#140)
- Add an option to rename the `subscriptions` association of targets (#161)
