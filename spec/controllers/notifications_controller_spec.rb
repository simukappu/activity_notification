require 'controllers/notifications_controller_shared_examples'

describe ActivityNotification::NotificationsController, type: :controller do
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

  it_behaves_like :notifications_controller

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

  context "with config.current_target_for_request" do
    include ActivityNotification::ControllerSpec::RequestUtility

    # The routes with :default_routes option in spec/rails_app/config/routes.rb
    around do |example|
      original = ActivityNotification.config.current_target_for_request
      example.run
      ActivityNotification.config.current_target_for_request = original
    end

    it "uses the signed-in target when the request has no target_id parameters" do
      ActivityNotification.config.current_target_for_request = ->(controller, target_class) { controller.is_a?(described_class) && target_class == User ? test_target : nil }
      get_with_compatibility :index, { target_type: target_type, routing_scope: :current }, valid_session
      expect(response.status).to eq(200)
      expect(assigns(:target)).to eq(test_target)
    end

    it "authorizes the request for the signed-in target with config.authorize_target_request" do
      ActivityNotification.config.current_target_for_request = ->(controller, target_class) { test_target }
      allow(ActivityNotification.config).to receive(:authorize_target_request).and_return(->(controller, target) { false })
      get_with_compatibility :index, { target_type: target_type, routing_scope: :current }, valid_session
      expect(response.status).to eq(403)
      expect(JSON.parse(response.body)["error"]["message"]).to eq("Unauthorized target")
    end

    it "returns 403 when it does not find the signed-in target" do
      ActivityNotification.config.current_target_for_request = ->(controller, target_class) { nil }
      get_with_compatibility :index, { target_type: target_type, routing_scope: :current }, valid_session
      expect(response.status).to eq(403)
      expect(JSON.parse(response.body)["error"]["message"]).to eq("Unauthenticated as default target")
      expect(assigns(:target)).to be_nil
    end

    it "returns 403 when it returns an instance of another class" do
      ActivityNotification.config.current_target_for_request = ->(controller, target_class) { create(:admin) }
      get_with_compatibility :index, { target_type: target_type, routing_scope: :current }, valid_session
      expect(response.status).to eq(403)
      expect(JSON.parse(response.body)["error"]["message"]).to eq("Unauthenticated as default target")
    end

    it "does not use it when the request has target_id parameters" do
      other_target = create(:user)
      ActivityNotification.config.current_target_for_request = ->(controller, target_class) { other_target }
      get_with_compatibility :index, { target_type: target_type, typed_target_param => test_target }, valid_session
      expect(response.status).to eq(200)
      expect(assigns(:target)).to eq(test_target)
    end
  end
end
