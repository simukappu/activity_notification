require 'channels/notification_channel_shared_examples'
# Devise registers the Warden callback of :timeoutable module when a model uses the module
require 'devise/hooks/timeoutable'

# @See https://github.com/palkan/action-cable-testing
describe ActivityNotification::NotificationWithDeviseChannel, type: :channel do
  let(:test_user)            { create(:confirmed_user) }
  let(:unauthenticated_user) { create(:confirmed_user) }
  let(:test_target)          { create(:admin, user: test_user) }
  let(:target_type)          { "Admin" }
  let(:typed_target_param)   { "admin_id" }
  let(:extra_params)         { { devise_type: :users } }
  let(:valid_session)        {}

  # Connects with Warden over the session, as Warden middleware does for the Action Cable request
  def connect_with_session(session)
    env = Rack::MockRequest.env_for('/cable').merge(Rails.application.env_config)
    env['rack.session'] = session
    # Devise configures Warden when the routes are finalized
    Devise.configure_warden!
    env['warden'] = Warden::Proxy.new(env, Warden::Manager.new(nil) { |config| config.merge!(Devise.warden_config) })
    @connection_env = env
    stub_connection
  end

  def stub_connection(identifiers = {})
    env = @connection_env
    super.tap { |connection| connection.define_singleton_method(:env) { env } if env }
  end

  def user_session(user, salt = user.authenticatable_salt)
    { "warden.user.user.key" => [[user.id], salt] }
  end

  def sign_in(user)
    connect_with_session(user_session(user))
  end

  before do
    @user_notification_action_cable_with_devise = User._notification_action_cable_with_devise
    User._notification_action_cable_with_devise = true
  end

  after do
    User._notification_action_cable_with_devise = @user_notification_action_cable_with_devise
  end

  context "signed in with devise as authenticated user" do
    before do
      sign_in test_user
    end
  
    it_behaves_like :notification_channel
  end

  context "signed in with devise as unauthenticated user" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    before do
      sign_in unauthenticated_user
    end

    it "does not start streaming before rejecting subscription" do
      # The stream name is built only when #subscribed calls stream_from
      allow(ActivityNotification.config).to receive(:notification_channel_prefix).and_call_original
      subscribe(target_params.merge({ typed_target_param => test_target }))
      expect(subscription).to be_rejected
      expect(ActivityNotification.config).not_to have_received(:notification_channel_prefix)
    end

    it "rejects subscription" do
      subscribe(target_params.merge({ typed_target_param => test_target }))
      expect(subscription).to be_rejected
      expect {
        expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      }.to raise_error(/Must be subscribed!/)
    end
  end

  context "unsigned in with devise" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    it "rejects subscription" do
      subscribe(target_params.merge({ typed_target_param => test_target }))
      expect(subscription).to be_rejected
      expect {
        expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      }.to raise_error(/Must be subscribed!/)
    end
  end

  context "without target_id and (typed_target)_id parameters for devise integrated channel with session data" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    def subscribe_with_session_key(session_key)
      connect_with_session({ "warden.user.user.key" => session_key })
      subscribe(target_params)
    end

    it "successfully subscribes with valid session data" do
      subscribe_with_session_key([[test_target.user.id], test_target.user.authenticatable_salt])
      expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
    end

    it "rejects subscription with an outdated authenticatable salt" do
      subscribe_with_session_key([[test_target.user.id], "outdated salt"])
      expect(subscription).to be_rejected
    end

    it "rejects subscription when a Warden callback rejects the session" do
      connect_with_session(user_session(test_target.user))
      allow_any_instance_of(Warden::Proxy).to receive(:authenticate) { throw :warden, scope: :user }
      subscribe(target_params)
      expect(subscription).to be_rejected
    end

    it "rejects subscription when Warden is not available on the connection" do
      @connection_env = nil
      stub_connection
      subscribe(target_params)
      expect(subscription).to be_rejected
    end

    it "rejects subscription with devise_type that is not a Devise model" do
      connect_with_session({ "warden.user.article.key" => [[1], "salt"] })
      subscribe(target_params.merge(devise_type: :articles))
      expect(subscription).to be_rejected
    end

    context "with config.action_cable_reauthentication_interval" do
      around do |example|
        original = ActivityNotification.config.action_cable_reauthentication_interval
        example.run
        ActivityNotification.config.action_cable_reauthentication_interval = original
      end

      before do
        @timers = []
        allow_any_instance_of(described_class).to receive(:start_periodic_timer) { |_channel, callback, every:| @timers << [callback, every]; double(shutdown: nil) }
        allow_any_instance_of(ActionCable::Channel::ConnectionStub).to receive(:server).and_return(double)
      end

      it "does not start a timer as default" do
        ActivityNotification.config.action_cable_reauthentication_interval = nil
        subscribe_with_session_key([[test_target.user.id], test_target.user.authenticatable_salt])
        expect(@timers).to be_empty
      end

      it "keeps streaming while the session is valid" do
        ActivityNotification.config.action_cable_reauthentication_interval = 60
        subscribe_with_session_key([[test_target.user.id], test_target.user.authenticatable_salt])
        expect(@timers.map(&:last)).to eq([60])
        subscription.instance_exec(&@timers.first.first)
        expect(subscription.streams).not_to be_empty
      end

      it "stops streaming when the session is no longer valid" do
        ActivityNotification.config.action_cable_reauthentication_interval = 60
        subscribe_with_session_key([[test_target.user.id], test_target.user.authenticatable_salt])
        connection.env['rack.session'].replace(user_session(test_target.user, "changed salt"))
        subscription.instance_exec(&@timers.first.first)
        expect(subscription.streams).to be_empty
      end

      it "stops streaming when authenticating the subscriber again raises an error" do
        ActivityNotification.config.action_cable_reauthentication_interval = 60
        subscribe_with_session_key([[test_target.user.id], test_target.user.authenticatable_salt])
        allow_any_instance_of(described_class).to receive(:find_current_target).and_raise(ActiveRecord::RecordNotFound)
        subscription.instance_exec(&@timers.first.first)
        expect(subscription.streams).to be_empty
      end

      it "does not check the inactivity timeout when it authenticates the subscriber again" do
        ActivityNotification.config.action_cable_reauthentication_interval = 60
        allow_any_instance_of(User).to receive(:timedout?).and_return(false)
        subscribe_with_session_key([[test_target.user.id], test_target.user.authenticatable_salt])
        allow_any_instance_of(User).to receive(:timedout?).and_return(true)
        subscription.instance_exec(&@timers.first.first)
        expect(subscription.streams).not_to be_empty
      end
    end

    context "with Devise timeoutable module" do
      before do
        # Same as Devise::Models::Timeoutable#timedout? with timeout_in = 30.minutes
        allow_any_instance_of(User).to receive(:timedout?) { |_user, last_access| !!(last_access && last_access <= 30.minutes.ago) }
      end

      def subscribe_with_last_request_at(last_request_at)
        connect_with_session(user_session(test_target.user).merge("warden.user.user.session" => { "last_request_at" => last_request_at }))
        subscribe(target_params)
      end

      it "successfully subscribes with a session within the timeout" do
        subscribe_with_last_request_at(5.minutes.ago.to_i)
        expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      end

      it "successfully subscribes with a session within the timeout stored as String" do
        subscribe_with_last_request_at(5.minutes.ago.utc.to_s)
        expect(subscription).not_to be_rejected
      end

      it "rejects subscription with a timed out session" do
        subscribe_with_last_request_at(1.hour.ago.to_i)
        expect(subscription).to be_rejected
      end

      it "successfully subscribes without the last request time as Devise does" do
        sign_in test_target.user
        subscribe(target_params)
        expect(subscription).not_to be_rejected
      end
    end

    it "rejects subscription for a resource that is not active for authentication" do
      unconfirmed_user = create(:user)
      create(:admin, user: unconfirmed_user)
      subscribe_with_session_key([[unconfirmed_user.id], unconfirmed_user.authenticatable_salt])
      expect(subscription).to be_rejected
    end
  end

  context "without target_id and (typed_target)_id parameters for devise integrated channel when finding current target fails" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    it "rejects subscription" do
      allow_any_instance_of(described_class).to receive(:find_current_target).and_raise(ActiveRecord::RecordNotFound)
      subscribe(target_params)
      expect(subscription).to be_rejected
    end
  end

  context "without target_id and (typed_target)_id parameters for devise integrated channel with devise_type option" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    before do
      sign_in test_target.user
    end

    it "successfully subscribes" do
      subscribe(target_params)
      expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      expect(subscription).to have_stream_from("activity_notification_channel_Admin##{test_target.id}")
    end
  end
end
