describe ActionDispatch::Routing::Mapper do
  describe "#notify_to with :default_routes option" do
    it "creates routes without target_id for the controllers without Devise integration" do
      expect(Rails.application.routes.recognize_path("/current/notifications", method: :get)).to eq(
        controller: "activity_notification/notifications", action: "index",
        target_type: "users", devise_default_routes: true, routing_scope: :current
      )
    end

    it "creates subscription routes without target_id with :with_subscription option" do
      expect(Rails.application.routes.recognize_path("/current/subscriptions", method: :get)).to eq(
        controller: "activity_notification/subscriptions", action: "index",
        target_type: "users", devise_default_routes: true, routing_scope: :current
      )
    end

    it "creates nested routes with target_id without the option" do
      route_set = ActionDispatch::Routing::RouteSet.new
      route_set.draw { notify_to :users, default_routes: false }
      expect(route_set.recognize_path("/users/1/notifications", method: :get)).to eq(
        controller: "activity_notification/notifications", action: "index", target_type: "users", user_id: "1"
      )
    end
  end
end
