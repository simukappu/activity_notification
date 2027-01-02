require 'generators/activity_notification/add_event_key_to_notifications/add_event_key_to_notifications_generator'

describe ActivityNotification::Generators::AddEventKeyToNotificationsGenerator, type: :generator do

  destination File.expand_path("../../../../tmp", __FILE__)

  before do
    prepare_destination
  end

  after do
    if ActivityNotification.config.orm == :active_record
      ActivityNotification::Notification.reset_column_information
    end
  end

  it 'runs generating migration task' do
    gen = generator
    expect(gen).to receive :create_migration_file
    gen.invoke_all
  end

  describe 'the generated files' do
    context 'without name argument' do
      before do
        run_generator
      end

      describe 'AddEventKeyToNotifications migration file' do
        subject { file(Dir["tmp/db/migrate/*_add_event_key_to_notifications.rb"].first.gsub!('tmp/', '')) }
        it { is_expected.to exist }
        it { is_expected.to contain(/class AddEventKeyToNotifications < ActiveRecord::Migration\[\d\.\d\]/) }
        it { is_expected.to contain(/add_column :notifications, :event_key,     :string/) }
        it { is_expected.to contain(/add_column :notifications, :event_version, :bigint/) }
        it { is_expected.to contain(/index_notifications_on_target_and_event_key/) }

        if ActivityNotification.config.orm == :active_record
          it 'can be executed to migrate scheme' do
            require subject
            old_verbose = ActiveRecord::Migration.verbose
            ActiveRecord::Migration.verbose = false
            begin
              AddEventKeyToNotifications.new.migrate(:down)
              ActivityNotification::Notification.reset_column_information
              expect(ActivityNotification::Notification.event_key_available?).to be false
            ensure
              AddEventKeyToNotifications.new.migrate(:up)
              ActivityNotification::Notification.reset_column_information
              ActiveRecord::Migration.verbose = old_verbose
            end
            expect(ActivityNotification::Notification.event_key_available?).to be true
          end
        end
      end
    end
  end
end
