require 'activity_notification/optional_targets/action_cable_api_channel'
describe ActivityNotification::OptionalTarget::ActionCableApiChannel do
  let(:test_instance) { ActivityNotification::OptionalTarget::ActionCableApiChannel.new(skip_initializing_target: true) }

  describe "as public instance methods" do
    describe "#to_optional_target_name" do
      it "is return demodulized symbol class name" do
        expect(test_instance.to_optional_target_name).to eq(:action_cable_api_channel)
      end
    end

    describe "#initialize_target" do
      it "does not raise NotImplementedError" do
        test_instance.initialize_target
      end
    end

    describe "#notify" do
      it "does not raise NotImplementedError" do
        test_instance.notify(create(:notification))
      end
    end
  end

  describe "#format_message" do
    let(:notification) { create(:notification, notifier: create(:user)) }

    it "embeds all columns of associated records with config.restrict_api_response_fields disabled" do
      allow(ActivityNotification.config).to receive(:restrict_api_response_fields).and_return(false)
      notification_json = test_instance.format_message(notification)[:notification].with_indifferent_access
      expect(notification_json[:target]).to include("email")
      expect(notification_json[:notifier]).to include("email")
    end

    context "with config.api_group_members_limit" do
      around do |example|
        original = ActivityNotification.config.api_group_members_limit
        ActivityNotification.config.api_group_members_limit = 1
        example.run
        ActivityNotification.config.api_group_members_limit = original
      end

      it "embeds the latest group members up to the limit" do
        2.times { |i| create(:notification, target: notification.target, group_owner: notification, created_at: notification.created_at + (i + 1).minutes) }
        notification_json = test_instance.format_message(notification)[:notification].with_indifferent_access
        expect(notification_json[:group_members].size).to eq(1)
      end
    end

    context "with config.restrict_api_response_fields enabled" do
      around do |example|
        original = ActivityNotification.config.restrict_api_response_fields
        ActivityNotification.config.restrict_api_response_fields = true
        example.run
        ActivityNotification.config.restrict_api_response_fields = original
      end

      it "excludes raw association columns from the embedded records and keeps printable methods" do
        notification_json = test_instance.format_message(notification)[:notification].with_indifferent_access
        expect(notification_json[:target]).to include("printable_target_name")
        expect(notification_json[:target]).not_to include("email")
        expect(notification_json[:notifier]).to include("printable_notifier_name")
        expect(notification_json[:notifier]).not_to include("email")
      end

      it "excludes stored copies of associated records" do
        notification_json = test_instance.format_message(notification)[:notification].with_indifferent_access
        expect(notification_json.keys).not_to include("stored_target", "stored_notifiable", "stored_group", "stored_notifier", "stored_group_members")
      end
    end
  end

  describe "as protected instance methods" do
    describe "#render_notification_message" do
      context "as default" do
        it "renders notification message as formatted JSON" do
          expect(test_instance.send(:render_notification_message, create(:notification)).with_indifferent_access[:notification].has_key?(:id)).to be_truthy
        end
      end
    end
  end
end
