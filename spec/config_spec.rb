describe ActivityNotification::Config do
  describe "config.mailer" do
    let(:notification) { create(:notification) }

    context "as default" do
      it "is configured with ActivityNotification::Mailer" do
        expect(ActivityNotification::Mailer).to receive(:send_notification_email).and_call_original
        notification.send_notification_email send_later: false
      end

      it "is not configured with CustomNotificationMailer" do
        expect(CustomNotificationMailer).not_to receive(:send_notification_email).and_call_original
        notification.send_notification_email send_later: false
      end
    end

    context "when it is configured with CustomNotificationMailer" do
      before do
        ActivityNotification.config.mailer = 'CustomNotificationMailer'
        ActivityNotification::Notification.set_notification_mailer
      end

      after do
        ActivityNotification.config.mailer = 'ActivityNotification::Mailer'
        ActivityNotification::Notification.set_notification_mailer
      end

      it "is configured with CustomMailer" do
        expect(CustomNotificationMailer).to receive(:send_notification_email).and_call_original
        notification.send_notification_email send_later: false
      end
    end
  end

  describe "ActivityNotification.deprecator" do
    it "returns a deprecator of activity_notification" do
      expect(ActivityNotification.deprecator).to be_a(ActiveSupport::Deprecation)
      expect(ActivityNotification.deprecator.gem_name).to eq("activity_notification")
    end
  end

  describe "config.enabled" do
    let(:config) { ActivityNotification::Config.new }

    it "raises ActivityNotification::ConfigError when it is set false" do
      expect { config.enabled = false }.to raise_error(ActivityNotification::ConfigError, /config.enabled has no effect/)
    end

    it "accepts true" do
      config.enabled = true
      expect(config.enabled).to eq(true)
    end
  end

  describe "defaults of secure configuration" do
    let(:config) { ActivityNotification::Config.new }

    it "restricts API response fields" do
      expect(config.restrict_api_response_fields).to eq(true)
    end

    it "limits group members embedded in API responses" do
      expect(config.api_group_members_limit).to eq(10)
    end

    it "authenticates subscribers of Devise channels again every 300 seconds" do
      expect(config.action_cable_reauthentication_interval).to eq(300)
    end

    it "configures no authorization of requests and subscriptions without Devise" do
      expect(config.authorize_target_request).to be_nil
      expect(config.authorize_target_subscription).to be_nil
      expect(config.current_target_for_request).to be_nil
      expect(config.current_target_for_subscription).to be_nil
    end
  end

  describe "config.composite_key_delimiter" do
    let(:config) { ActivityNotification::Config.new }

    it "raises ActivityNotification::ConfigError for a delimiter that can occur in class names with dynamoid ORM" do
      config.orm = :dynamoid
      expect { config.composite_key_delimiter = ':' }.to raise_error(ActivityNotification::ConfigError, /can occur in class names/)
      expect { config.composite_key_delimiter = '' }.to raise_error(ActivityNotification::ConfigError, /can occur in class names/)
    end

    it "raises ActivityNotification::ConfigError when dynamoid ORM is set after such a delimiter" do
      config.composite_key_delimiter = '_'
      expect { config.orm = :dynamoid }.to raise_error(ActivityNotification::ConfigError, /can occur in class names/)
    end

    it "accepts a delimiter that does not occur in class names with dynamoid ORM" do
      config.orm = :dynamoid
      config.composite_key_delimiter = '|'
      expect(config.composite_key_delimiter).to eq('|')
    end

    it "accepts any delimiter with other ORMs" do
      config.orm = :active_record
      config.composite_key_delimiter = ':'
      expect(config.composite_key_delimiter).to eq(':')
    end
  end

  describe "config.store_with_associated_records" do
    let(:target) { create(:confirmed_user) }

    context "when it is configured as true" do
      if ActivityNotification.config.orm == :active_record
        it "raises ActivityNotification::ConfigError when you use active_record ORM" do
          expect { ActivityNotification.config.store_with_associated_records = true }.to raise_error(ActivityNotification::ConfigError)
        end
      else
        before do
          @original = ActivityNotification.config.store_with_associated_records
          ActivityNotification.config.store_with_associated_records = true
          load Rails.root.join("../../lib/activity_notification/orm/#{ActivityNotification.config.orm}/notification.rb").to_s
          @notification = create(:notification, target: target)
        end

        after do
          ActivityNotification.config.store_with_associated_records = @original
          load Rails.root.join("../../lib/activity_notification/orm/#{ActivityNotification.config.orm}/notification.rb").to_s
        end

        it "stores notification with associated records" do
          expect(@notification.target).to eq(target)
          expect(@notification.stored_target["id"].to_s).to eq(target.id.to_s)
        end
      end
    end

    context "when it is configured as false" do
      before do
        @original = ActivityNotification.config.store_with_associated_records
        ActivityNotification.config.store_with_associated_records = false
        load Rails.root.join("../../lib/activity_notification/orm/#{ActivityNotification.config.orm}/notification.rb").to_s
        @notification = create(:notification, target: target)
      end

      after do
        ActivityNotification.config.store_with_associated_records = @original
        load Rails.root.join("../../lib/activity_notification/orm/#{ActivityNotification.config.orm}/notification.rb").to_s
      end

      it "does not store notification with associated records" do
        expect(@notification.target).to eq(target)
        begin
          expect(@notification.stored_target).to be_nil
        rescue NoMethodError
        end
      end
    end
  end
end
