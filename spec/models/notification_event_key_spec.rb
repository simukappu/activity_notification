describe ActivityNotification::Notification, type: :model do
  include ActiveJob::TestHelper

  # Optional target to record published notifications
  class EventKeyRecordingTarget < ActivityNotification::OptionalTarget::Base
    attr_reader :notified
    def initialize_target(options = {})
      @notified = []
    end

    def notify(notification, options = {})
      @notified << notification.parameters.dup
    end
  end

  let(:event_key) { "agent_run/1/progress" }

  before do
    ActiveJob::Base.queue_adapter = :test
    ActivityNotification::Mailer.deliveries.clear
    @author_user = create(:confirmed_user)
    @user        = create(:confirmed_user)
    @article     = create(:article, user: @author_user)
    @comment     = create(:comment, article: @article, user: @user)
    @recording_target    = EventKeyRecordingTarget.new
    @action_cable_target = ActivityNotification::OptionalTarget::ActionCableChannel.new
    allow(@action_cable_target).to receive(:notify)
    @current_optional_targets = Comment._optional_targets[:users]
    Comment.acts_as_notifiable :users, optional_targets: ->{ [@recording_target, @action_cable_target] }
    allow_any_instance_of(described_class).to receive(:optional_target_subscribed?).and_return(true)
  end

  after do
    Comment._optional_targets[:users] = @current_optional_targets
  end

  def notify_event(parameters: {}, **options)
    described_class.notify_to(@author_user, @comment, { parameters: parameters, event_key: event_key, send_later: false }.merge(options))
  end

  describe "with :event_key option" do
    it "creates a notification with the event key and the event version" do
      notification = notify_event(parameters: { progress: 10 }, event_version: 1)
      expect(notification.event_result).to eq(:created)
      expect(notification.event_key).to eq(event_key)
      expect(notification.event_version).to eq(1)
      expect(notification.parameters.symbolize_keys[:progress]).to eq(10)
      expect(@author_user.notifications.count).to eq(1)
    end

    it "sends email and publishes to optional targets for the created notification" do
      notify_event
      expect(ActivityNotification::Mailer.deliveries.size).to eq(1)
      expect(@recording_target.notified.size).to eq(1)
      expect(@action_cable_target).to have_received(:notify).once
    end

    it "returns the existing notification without creating, sending or publishing for the same event" do
      created = notify_event(parameters: { progress: 10 })
      notification = notify_event(parameters: { progress: 20 })
      expect(notification.id).to eq(created.id)
      expect(notification.event_result).to eq(:duplicated)
      expect(notification.parameters.symbolize_keys[:progress]).to eq(10)
      expect(@author_user.notifications.count).to eq(1)
      expect(ActivityNotification::Mailer.deliveries.size).to eq(1)
      expect(@recording_target.notified.size).to eq(1)
      expect(@action_cable_target).to have_received(:notify).once
    end

    it "creates a notification for each target with the same event key" do
      notifications = described_class.notify(:users, @comment, event_key: event_key, send_email: false)
      expect(notifications.size).to be >= 1
      expect(notifications.map(&:event_result).uniq).to eq([:created])
      expect(described_class.notify(:users, @comment, event_key: event_key, send_email: false).map(&:event_result).uniq).to eq([:duplicated])
      expect(described_class.where(event_key: event_key).count).to eq(notifications.size) unless ActivityNotification.config.orm == :dynamoid
    end

    it "does not store the options for event keys as parameters" do
      notification = notify_event(event_version: 1)
      expect(notification.parameters.keys.map(&:to_s)).not_to include("event_key", "event_version", "update_existing")
    end

    it "creates notifications without event keys as before" do
      notification = described_class.notify_to(@author_user, @comment, send_email: false)
      expect(notification.event_result).to be_nil
      expect(notification.event_key).to be_nil
    end

    it "returns the notification stored by another process when storing the notification conflicts" do
      if ActivityNotification.config.orm == :mongoid
        described_class.create_indexes
      end
      created = notify_event(parameters: { progress: 10 })
      # Another process stores the notification after this process checks that it does not exist
      calls = 0
      allow(described_class).to receive(:find_event_notification).and_wrap_original { |method, *args| (calls += 1) == 1 ? nil : method.call(*args) }
      notification = notify_event(parameters: { progress: 20 })
      expect(notification.id).to eq(created.id)
      expect(notification.event_result).to eq(:duplicated)
      expect(@author_user.notifications.count).to eq(1)
    end

    it "raises the conflict error when it cannot find the conflicting notification" do
      allow_any_instance_of(described_class).to receive(:save_event_notification).and_raise(conflict_error)
      allow(described_class).to receive(:find_event_notification).and_return(nil)
      expect { notify_event }.to raise_error(conflict_error.class)
    end

    it "raises other errors when storing the notification" do
      allow_any_instance_of(described_class).to receive(:save_event_notification).and_raise(RuntimeError, "storage error")
      expect { notify_event }.to raise_error(RuntimeError, "storage error")
    end

    it "raises ConfigError when the columns for event keys do not exist" do
      allow(described_class).to receive(:event_key_available?).and_return(false)
      expect { notify_event }.to raise_error(ActivityNotification::ConfigError, /add_event_key_to_notifications/)
    end

    it "raises ArgumentError for invalid options" do
      expect { notify_event(event_key: :symbol_key) }.to raise_error(ArgumentError, /must be a String/)
      expect { notify_event(event_key: " ") }.to raise_error(ArgumentError, /must not be blank/)
      expect { notify_event(event_key: "a" * 192) }.to raise_error(ArgumentError, /191 characters or less/)
      expect { notify_event(event_version: "1") }.to raise_error(ArgumentError, /must be an Integer/)
      expect { notify_event(update_existing: true) }.to raise_error(ArgumentError, /needs :event_version option/)
      expect { described_class.notify_to(@author_user, @comment, event_version: 1) }.to raise_error(ArgumentError, /need :event_key option/)
      expect { described_class.notify_to(@author_user, @comment, update_existing: true) }.to raise_error(ArgumentError, /need :event_key option/)
    end
  end

  describe "with :update_existing option" do
    before do
      @created = notify_event(parameters: { progress: 10 }, event_version: 1, update_existing: true)
    end

    it "creates the first notification as usual" do
      expect(@created.event_result).to eq(:created)
      expect(@recording_target.notified.size).to eq(1)
    end

    it "updates the parameters with a newer event version and broadcasts only to Action Cable channels" do
      notification = notify_event(parameters: { progress: 60 }, event_version: 3, update_existing: true)
      expect(notification.id).to eq(@created.id)
      expect(notification.event_result).to eq(:updated)
      expect(notification.event_version).to eq(3)
      expect(notification.parameters.symbolize_keys[:progress]).to eq(60)
      expect(described_class.find(@created.id).parameters.symbolize_keys[:progress]).to eq(60)
      expect(@action_cable_target).to have_received(:notify).twice
      expect(@recording_target.notified.size).to eq(1)
      expect(ActivityNotification::Mailer.deliveries.size).to eq(1)
    end

    it "does not update or broadcast with an older or the same event version" do
      notify_event(parameters: { progress: 60 }, event_version: 3, update_existing: true)
      [2, 3].each do |event_version|
        notification = notify_event(parameters: { progress: 30 }, event_version: event_version, update_existing: true)
        expect(notification.event_result).to eq(:stale)
        expect(notification.parameters.symbolize_keys[:progress]).to eq(60)
      end
      expect(described_class.find(@created.id).event_version).to eq(3)
      expect(@action_cable_target).to have_received(:notify).twice
    end

    it "updates the notification stored without an event version" do
      other = described_class.notify_to(@user, @comment, event_key: event_key, send_email: false)
      notification = described_class.notify_to(@user, @comment, event_key: event_key, parameters: { progress: 50 }, event_version: 1, update_existing: true, send_email: false)
      expect(notification.id).to eq(other.id)
      expect(notification.event_result).to eq(:updated)
    end

    it "does not change the opened state" do
      @created.open!
      notification = notify_event(parameters: { progress: 60 }, event_version: 2, update_existing: true)
      expect(notification.event_result).to eq(:updated)
      expect(described_class.find(@created.id).opened?).to be true
    end

    it "does not broadcast the updated notification with publish_optional_targets: false" do
      notify_event(parameters: { progress: 60 }, event_version: 2, update_existing: true, publish_optional_targets: false)
      expect(@action_cable_target).to have_received(:notify).once
    end
  end

  if ActivityNotification.config.orm == :dynamoid
    describe "#update_event with Dynamoid" do
      before do
        @notification = notify_event(parameters: { progress: 10 }, event_version: 1)
      end

      it "retries when another process updated the notification" do
        calls = 0
        allow(described_class).to receive(:update_fields).and_wrap_original { |method, *args| (calls += 1) == 1 ? nil : method.call(*args) }
        expect(@notification.update_event({ progress: 20 }, 2)).to be true
        expect(calls).to eq(2)
        expect(described_class.find(@notification.id).event_version).to eq(2)
      end

      it "returns false when the conditional updates keep failing" do
        allow(described_class).to receive(:update_fields).and_return(nil)
        expect(@notification.update_event({ progress: 20 }, 2)).to be false
      end

      it "returns false when the notification no longer exists" do
        allow(described_class).to receive(:find).and_return(nil)
        expect(@notification.update_event({ progress: 20 }, 2)).to be false
      end
    end
  end

  describe "#publish_to_optional_targets" do
    it "publishes only to the optional targets of the given classes with :only option" do
      notification = described_class.notify_to(@author_user, @comment, send_email: false, publish_optional_targets: false)
      result = notification.publish_to_optional_targets({}, only: [ActivityNotification::OptionalTarget::ActionCableChannel])
      expect(result.keys).to eq([:action_cable_channel])
      expect(@recording_target.notified).to be_empty
    end
  end

  def conflict_error
    case ActivityNotification.config.orm
    when :mongoid  then Mongo::Error::OperationFailure.new("E11000 duplicate key error", nil, code: 11000)
    when :dynamoid then Dynamoid::Errors::RecordNotUnique.new(Dynamoid::Errors::ConditionalCheckFailedException.new("conflict"), described_class.new)
    else ActiveRecord::RecordNotUnique.new("duplicate")
    end
  end
end
