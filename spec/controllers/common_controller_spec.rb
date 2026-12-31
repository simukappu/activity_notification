require 'controllers/dummy_common_controller'

describe ActivityNotification::DummyCommonController, type: :controller do

  describe "#set_index_options" do
    it "raises NotImplementedError" do
      expect { controller.send(:set_index_options) }
        .to raise_error(NotImplementedError, /You have to implement .+#set_index_options/)
    end
  end

  describe "#load_index" do
    it "raises NotImplementedError" do
      expect { controller.send(:load_index) }
        .to raise_error(NotImplementedError, /You have to implement .+#load_index/)
    end
  end

  describe "#reject_devise_route_without_devise_authentication" do
    it "raises ConfigError for a route with devise_type in path parameters" do
      allow(controller.request).to receive(:path_parameters).and_return({ devise_type: 'users' })
      expect { controller.send(:reject_devise_route_without_devise_authentication) }
        .to raise_error(ActivityNotification::ConfigError, /is routed with the :with_devise option/)
    end

    it "does nothing for a route without devise_type in path parameters" do
      allow(controller.request).to receive(:path_parameters).and_return({})
      allow(controller).to receive(:params).and_return(ActionController::Parameters.new(devise_type: 'users'))
      expect { controller.send(:reject_devise_route_without_devise_authentication) }.not_to raise_error
    end

    it "does nothing for a controller with Devise authentication" do
      devise_controller = ActivityNotification::NotificationsWithDeviseController.new
      devise_controller.request = ActionDispatch::TestRequest.create
      allow(devise_controller.request).to receive(:path_parameters).and_return({ devise_type: 'users' })
      expect { devise_controller.send(:reject_devise_route_without_devise_authentication) }.not_to raise_error
    end
  end

  describe "#controller_path" do
    it "raises NotImplementedError" do
      expect { controller.send(:controller_path) }
        .to raise_error(NotImplementedError, /You have to implement .+#controller_path/)
    end
  end
end