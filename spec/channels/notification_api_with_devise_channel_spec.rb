require 'channels/notification_api_channel_shared_examples'

# @See https://github.com/palkan/action-cable-testing
describe ActivityNotification::NotificationApiWithDeviseChannel, type: :channel do
  let(:test_user)            { create(:confirmed_user) }
  let(:unauthenticated_user) { create(:confirmed_user) }
  let(:test_target)          { create(:admin, user: test_user) }
  let(:target_type)          { "Admin" }
  let(:typed_target_param)   { "admin_id" }
  let(:extra_params)         { { devise_type: :users } }
  let(:valid_session)        {}

  # @See https://github.com/lynndylanhurley/devise_token_auth
  def sign_in(current_target)
    @auth_headers = current_target.create_new_auth_token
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
  
    it_behaves_like :notification_api_channel
  end

  context "signed in with devise as unauthenticated user" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    before do
      sign_in unauthenticated_user
    end

    it "does not start streaming before rejecting subscription" do
      # The stream name is built only when #subscribed calls stream_from
      allow(ActivityNotification.config).to receive(:notification_api_channel_prefix).and_call_original
      subscribe(target_params.merge({ typed_target_param => test_target }))
      expect(subscription).to be_rejected
      expect(ActivityNotification.config).not_to have_received(:notification_api_channel_prefix)
    end

    it "rejects subscription" do
      subscribe(target_params.merge({ typed_target_param => test_target }).merge(@auth_headers))
      expect(subscription).to be_rejected
      expect {
        expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_api_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      }.to raise_error(/Must be subscribed!/)
    end
  end

  context "unsigned in with devise" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    it "rejects subscription" do
      subscribe(target_params.merge({ typed_target_param => test_target }))
      expect(subscription).to be_rejected
      expect {
        expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_api_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      }.to raise_error(/Must be subscribed!/)
    end
  end

  context "without target_id and (typed_target)_id parameters for devise integrated channel with invalid credentials" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    before do
      sign_in test_target.user
    end

    it "rejects subscription with unknown uid" do
      subscribe(target_params.merge(@auth_headers).merge('uid' => 'unknown@example.com'))
      expect(subscription).to be_rejected
    end

    it "rejects subscription with invalid token" do
      subscribe(target_params.merge(@auth_headers).merge('access-token' => 'invalid'))
      expect(subscription).to be_rejected
    end

    it "rejects subscription with uid that is not a String without querying the uid" do
      expect(User).not_to receive(:find_by)
      subscribe(target_params.merge(@auth_headers).merge('uid' => { '$regex' => '.*' }))
      expect(subscription).to be_rejected
    end

    it "rejects subscription with devise_type that is not a Devise model without querying it" do
      expect(Article).not_to receive(:find_by)
      subscribe(target_params.merge(@auth_headers).merge(devise_type: 'articles'))
      expect(subscription).to be_rejected
    end

    it "rejects subscription with access-token that is not a String" do
      subscribe(target_params.merge(@auth_headers).merge('access-token' => ['invalid']))
      expect(subscription).to be_rejected
    end
  end

  context "with config.action_cable_reauthentication_interval" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    around do |example|
      original = ActivityNotification.config.action_cable_reauthentication_interval
      ActivityNotification.config.action_cable_reauthentication_interval = 60
      example.run
      ActivityNotification.config.action_cable_reauthentication_interval = original
    end

    before do
      sign_in test_target.user
      @timers = []
      allow_any_instance_of(described_class).to receive(:start_periodic_timer) { |_channel, callback, every:| @timers << [callback, every]; double(shutdown: nil) }
      allow_any_instance_of(ActionCable::Channel::ConnectionStub).to receive(:server).and_return(double)
      subscribe(target_params.merge(@auth_headers))
    end

    it "keeps streaming while the token is valid" do
      expect(@timers.map(&:last)).to eq([60])
      subscription.instance_exec(&@timers.first.first)
      expect(subscription.streams).not_to be_empty
    end

    it "stops streaming when the token is revoked" do
      test_target.user.update!(tokens: {})
      subscription.instance_exec(&@timers.first.first)
      expect(subscription.streams).to be_empty
    end
  end

  context "without target_id and (typed_target)_id parameters for devise integrated channel with devise_type option" do
    let(:target_params) { { target_type: target_type, devise_type: :users } }

    before do
      sign_in test_target.user
    end

    it "successfully subscribes" do
      subscribe(target_params.merge(@auth_headers))
      expect(subscription).to have_stream_from("#{ActivityNotification.config.notification_api_channel_prefix}_#{test_target.to_class_name}#{ActivityNotification.config.composite_key_delimiter}#{test_target.id}")
      expect(subscription).to have_stream_from("activity_notification_api_channel_Admin##{test_target.id}")
    end
  end
end
