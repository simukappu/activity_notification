require 'controllers/notifications_api_controller_shared_examples'

describe ActivityNotification::NotificationsApiController, type: :controller do
  let(:test_target)        { create(:user) }
  let(:target_type)        { :users }
  let(:typed_target_param) { :user_id }
  let(:extra_params)       { {} }
  let(:valid_session)      {}

  # The controllers without Devise integration reject requests unless config.authorize_target_request is configured
  around do |example|
    original = ActivityNotification.config.authorize_target_request
    ActivityNotification.config.authorize_target_request = ->(controller, target) { true }
    example.run
    ActivityNotification.config.authorize_target_request = original
  end

  it_behaves_like :notifications_api_controller

  context "with config.authorize_target_request" do
    include ActivityNotification::ControllerSpec::RequestUtility

    around do |example|
      original = ActivityNotification.config.authorize_target_request
      example.run
      ActivityNotification.config.authorize_target_request = original
    end

    it "returns 403 when it returns false" do
      ActivityNotification.config.authorize_target_request = ->(controller, target) { false }
      get_with_compatibility :index, { target_type: target_type, typed_target_param => test_target }, valid_session
      expect(response.status).to eq(403)
      expect(JSON.parse(response.body)["error"]["message"]).to eq("Unauthorized target")
    end

    it "passes the controller and the target and processes the request when it returns true" do
      ActivityNotification.config.authorize_target_request = ->(controller, target) { controller.is_a?(described_class) && target == test_target }
      get_with_compatibility :index, { target_type: target_type, typed_target_param => test_target }, valid_session
      expect(response.status).to eq(200)
    end

    it "returns 403 when it is not configured" do
      ActivityNotification.config.authorize_target_request = nil
      get_with_compatibility :index, { target_type: target_type, typed_target_param => test_target }, valid_session
      expect(response.status).to eq(403)
      expect(JSON.parse(response.body)["error"]["type"]).to eq("config.authorize_target_request is not configured")
    end
  end

  describe "/api/v#{ActivityNotification::GEM_VERSION::MAJOR}", type: :request do
    let(:root_path)          { "/api/v#{ActivityNotification::GEM_VERSION::MAJOR}" }
    let(:test_target)        { create(:user) }
    let(:target_type)        { :users }

    it_behaves_like :notifications_api_request
  end
end