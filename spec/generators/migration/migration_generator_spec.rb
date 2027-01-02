require 'generators/activity_notification/migration/migration_generator'

describe ActivityNotification::Generators::MigrationGenerator, type: :generator do

  # setup_default_destination
  destination File.expand_path("../../../../tmp", __FILE__)

  before do
    prepare_destination
  end

  after do
    if ActivityNotification.config.orm == :active_record
      ActivityNotification::Notification.reset_column_information
      ActivityNotification::Subscription.reset_column_information
    end
  end

  it 'runs generating migration tasks' do
    gen = generator
    expect(gen).to receive :create_migrations
    gen.invoke_all
  end

  describe 'the generated files' do
    context 'without name argument' do
      before do
        run_generator
      end

      describe 'CreateNotifications migration file' do
        subject { file(Dir["tmp/db/migrate/*_create_activity_notification_tables.rb"].first.gsub!('tmp/', '')) }
        it { is_expected.to exist }
        it { is_expected.to contain(/class CreateActivityNotificationTables < ActiveRecord::Migration\[\d\.\d\]/) }
        it { is_expected.to contain(/t.string     :event_key/) }
        it { is_expected.to contain(/t.bigint     :event_version/) }
        it { is_expected.to contain(/index_notifications_on_target_and_event_key/) }

        if ActivityNotification.config.orm == :active_record
          it 'can be executed to migrate scheme' do
            require subject
            # Suppress migration output during tests
            old_verbose = ActiveRecord::Migration.verbose
            ActiveRecord::Migration.verbose = false
            begin
              CreateActivityNotificationTables.new.migrate(:down)
              CreateActivityNotificationTables.new.migrate(:up)
            ensure
              ActiveRecord::Migration.verbose = old_verbose
            end
          end
        end
      end
    end

    context 'with CreateCustomNotifications as name argument' do
      before do
        run_generator %w(CreateCustomNotifications --tables notifications)
      end

      describe 'CreateCustomNotifications migration file' do
        subject { file(Dir["tmp/db/migrate/*_create_custom_notifications.rb"].first.gsub!('tmp/', '')) }
        it { is_expected.to exist }
        it { is_expected.to contain(/class CreateCustomNotifications < ActiveRecord::Migration\[\d\.\d\]/) }

        if ActivityNotification.config.orm == :active_record
          it 'can be executed to migrate scheme' do
            require subject
            # Suppress migration output during tests
            old_verbose = ActiveRecord::Migration.verbose
            ActiveRecord::Migration.verbose = false
            begin
              CreateActivityNotificationTables.new.migrate(:down)
              CreateActivityNotificationTables.new.migrate(:up)
            ensure
              ActiveRecord::Migration.verbose = old_verbose
            end
          end
        end
      end
    end
  end
end