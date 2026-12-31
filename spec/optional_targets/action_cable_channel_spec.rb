require 'activity_notification/optional_targets/action_cable_channel'
describe ActivityNotification::OptionalTarget::ActionCableChannel do
  let(:test_instance) { ActivityNotification::OptionalTarget::ActionCableChannel.new(skip_initializing_target: true) }

  describe "as public instance methods" do
    describe "#to_optional_target_name" do
      it "is return demodulized symbol class name" do
        expect(test_instance.to_optional_target_name).to eq(:action_cable_channel)
      end
    end

    describe "#initialize_target" do
      it "does not raise NotImplementedError" do
        test_instance.initialize_target
      end
    end

    describe "#notify" do
      it "does not raise NotImplementedError" do
        test_instance.notify(create(:notification))
      end
    end
  end

  describe "#format_message" do
    let(:notification) { create(:notification, key: 'article.update', parameters: { article_title: '<img src=x onerror=alert(1)>' }) }

    it "broadcasts the rendered template as the view" do
      expect(test_instance.format_message(notification)[:view]).to be_include("<div class='notification_list")
    end

    it "escapes the i18n text in the view with i18n option" do
      view = test_instance.format_message(notification, i18n: true)[:view]
      expect(view).to eq('Article &quot;&lt;img src=x onerror=alert(1)&gt;&quot; has been updated')
    end

    it "escapes the i18n text in the view with fallback: :text option" do
      view = test_instance.format_message(notification, partial_root: 'activity_notification/optional_targets/hoge', fallback: :text)[:view]
      expect(view).to eq('Article &quot;&lt;img src=x onerror=alert(1)&gt;&quot; has been updated')
    end

    it "keeps the i18n text unescaped in the text" do
      expect(test_instance.format_message(notification, i18n: true)[:text]).to eq('Article "<img src=x onerror=alert(1)>" has been updated')
    end
  end

  describe "as protected instance methods" do
    describe "#render_notification_message" do
      context "as default" do
        it "renders notification message with default template" do
          expect(test_instance.send(:render_notification_message, create(:notification))).to be_include("<div class='notification_list") 
        end
      end

      context "with unexisting template as fallback option" do
        it "raise ActionView::MissingTemplate" do
          expect { expect(test_instance.send(:render_notification_message, create(:notification), fallback: :hoge)) }
            .to raise_error(ActionView::MissingTemplate)
        end
      end
    end
  end
end
