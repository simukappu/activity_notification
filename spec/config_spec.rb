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

  describe "config.enabled" do
    let(:config) { ActivityNotification::Config.new }

    it "shows a deprecation warning when it is set false" do
      expect(ActivityNotification.deprecator).to receive(:warn).with(/config.enabled has no effect/)
      config.enabled = false
      expect(config.enabled).to eq(false)
    end

    it "shows no deprecation warning when it is set true" do
      expect(ActivityNotification.deprecator).not_to receive(:warn)
      config.enabled = true
      expect(config.enabled).to eq(true)
    end
  end

  describe "config.restrict_api_response_fields" do
    let(:config) { ActivityNotification::Config.new }

    before do
      ActivityNotification.instance_variable_set(:@warned_deprecations, {})
    end

    it "returns false and shows a deprecation warning once when it is not configured" do
      expect(ActivityNotification.deprecator).to receive(:warn).with(/config.restrict_api_response_fields is not configured/).once
      expect(config.restrict_api_response_fields).to eq(false)
      expect(config.restrict_api_response_fields).to eq(false)
    end

    it "shows no deprecation warning when it is configured" do
      expect(ActivityNotification.deprecator).not_to receive(:warn)
      config.restrict_api_response_fields = false
      expect(config.restrict_api_response_fields).to eq(false)
      config.restrict_api_response_fields = true
      expect(config.restrict_api_response_fields).to eq(true)
    end
  end

  describe "config.composite_key_delimiter" do
    let(:config) { ActivityNotification::Config.new }

    it "shows a deprecation warning for a delimiter that can occur in class names with dynamoid ORM" do
      config.orm = :dynamoid
      expect(ActivityNotification.deprecator).to receive(:warn).with(/can occur in class names/).twice
      config.composite_key_delimiter = ':'
      config.composite_key_delimiter = ''
      expect(config.composite_key_delimiter).to eq('')
    end

    it "shows a deprecation warning when dynamoid ORM is set after such a delimiter" do
      config.composite_key_delimiter = '_'
      expect(ActivityNotification.deprecator).to receive(:warn).with(/can occur in class names/)
      config.orm = :dynamoid
    end

    it "shows no deprecation warning for a delimiter that does not occur in class names" do
      config.orm = :dynamoid
      expect(ActivityNotification.deprecator).not_to receive(:warn)
      config.composite_key_delimiter = '|'
    end

    it "shows no deprecation warning with other ORMs" do
      config.orm = :active_record
      expect(ActivityNotification.deprecator).not_to receive(:warn)
      config.composite_key_delimiter = ':'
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
