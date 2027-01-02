require 'controllers/subscriptions_api_controller_shared_examples'

describe ActivityNotification::SubscriptionsApiController, type: :controller do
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

  it_behaves_like :subscriptions_api_controller

  describe "/api/v#{ActivityNotification::GEM_VERSION::MAJOR}", type: :request do
    let(:root_path)          { "/api/v#{ActivityNotification::GEM_VERSION::MAJOR}" }
    let(:test_target)        { create(:user) }
    let(:target_type)        { :users }

    it_behaves_like :subscriptions_api_request
  end
end