require 'channels/notification_api_channel_shared_examples'

# @See https://github.com/palkan/action-cable-testing
describe ActivityNotification::NotificationApiChannel, type: :channel do
  let(:test_target)        { create(:user) }
  let(:target_type)        { "User" }
  let(:typed_target_param) { "user_id" }
  let(:extra_params)       { {} }

  # The channels without Devise integration reject subscriptions unless config.authorize_target_subscription is configured
  around do |example|
    original = ActivityNotification.config.authorize_target_subscription
    ActivityNotification.config.authorize_target_subscription = ->(channel, target) { true }
    example.run
    ActivityNotification.config.authorize_target_subscription = original
  end

  context "with config.authorize_target_subscription" do
    around do |example|
      original_authorizer = ActivityNotification.config.authorize_target_subscription
      original_with_devise = User._notification_action_cable_with_devise
      User._notification_action_cable_with_devise = false
      example.run
      ActivityNotification.config.authorize_target_subscription = original_authorizer
      User._notification_action_cable_with_devise = original_with_devise
    end

    it "rejects subscription when it returns false" do
      ActivityNotification.config.authorize_target_subscription = ->(channel, target) { false }
      subscribe(target_type: target_type, target_id: test_target.id)
      expect(subscription).to be_rejected
    end

    it "rejects subscription when it raises an error" do
      ActivityNotification.config.authorize_target_subscription = ->(channel, target) { raise "error" }
      subscribe(target_type: target_type, target_id: test_target.id)
      expect(subscription).to be_rejected
    end

    it "passes the channel and the target and subscribes when it returns true" do
      ActivityNotification.config.authorize_target_subscription = ->(channel, target) { channel.is_a?(described_class) && target == test_target }
      subscribe(target_type: target_type, target_id: test_target.id)
      expect(subscription).not_to be_rejected
    end

    it "rejects subscription when it is not configured" do
      ActivityNotification.config.authorize_target_subscription = nil
      subscribe(target_type: target_type, target_id: test_target.id)
      expect(subscription).to be_rejected
    end

    it "rejects subscription for a target that does not allow Action Cable broadcasting" do
      allow_any_instance_of(User).to receive(:notification_action_cable_allowed?).and_return(false)
      subscribe(target_type: target_type, target_id: test_target.id)
      expect(subscription).to be_rejected
    end
  end

  it "rejects subscription for target_type that is not a target without querying the model" do
    article = create(:article)
    expect(Article).not_to receive(:find_by!)
    subscribe(target_type: "Article", target_id: article.id)
    expect(subscription).to be_rejected
  end

  it "does not allow clients to call subscribed as an action" do
    expect(described_class.action_methods).not_to include("subscribed")
  end

  context "when target.notification_action_cable_with_devise? returns true" do
    before do
      @user_notification_action_cable_with_devise = User._notification_action_cable_with_devise
      User._notification_action_cable_with_devise = true
    end

    after do
      User._notification_action_cable_with_devise = @user_notification_action_cable_with_devise
    end

    it "rejects subscription even if target_type and target_id parameters are passed" do
      subscribe({ target_type: target_type, target_id: test_target.id })
      expect(subscription).to be_rejected
      expect {
        expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_api_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      }.to raise_error(/Must be subscribed!/)
    end
  end

  context "when target.notification_action_cable_with_devise? returns false" do
    before do
      @user_notification_action_cable_with_devise = User._notification_action_cable_with_devise
      User._notification_action_cable_with_devise = false
      @auth_headers = {}
    end

    after do
      User._notification_action_cable_with_devise = @user_notification_action_cable_with_devise
    end

    it "successfully subscribes with target_type and target_id parameters" do
      subscribe({ target_type: target_type, target_id: test_target.id })
      expect(subscription).to be_confirmed
      expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_api_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      expect(subscription).to have_stream_from("activity_notification_api_channel_User##{test_target.id}")
    end

    it "rejects subscription when streaming fails" do
      allow(ActivityNotification.config).to receive(:notification_api_channel_prefix).and_raise(StandardError)
      subscribe({ target_type: target_type, target_id: test_target.id })
      expect(subscription).to be_rejected
    end

    it_behaves_like :notification_api_channel
  end
end
