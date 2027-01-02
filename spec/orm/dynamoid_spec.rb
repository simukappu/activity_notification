if ActivityNotification.config.orm == :dynamoid
  describe Dynamoid::Criteria::None do
    let(:none) { ActivityNotification::Notification.none }

    it "is a Dynamoid::Criteria::None" do
      expect(none).to be_a(Dynamoid::Criteria::None)
    end

    context "== operator" do
      it "returns true against other None object" do
        expect(none).to eq(ActivityNotification::Notification.none)
      end

      it "returns false against other objects" do
        expect(none).not_to eq(1)
      end
    end

    context "records" do
      it "returns empty array" do
        expect(none.records).to eq([])
      end
    end

    context "all" do
      it "returns empty array" do
        expect(none.all).to eq([])
      end
    end

    context "count" do
      it "returns 0" do
        expect(none.count).to eq(0)
      end
    end

    context "delete_all" do
      it "does nothing" do
        expect(none.delete_all).to be_nil
      end
    end

    context "with records in the table" do
      before do
        @notification = create(:notification)
      end

      context "first" do
        it "returns nil" do
          expect(none.first).to be_nil
        end

        it "returns empty array with limit" do
          expect(none.first(2)).to eq([])
        end
      end

      context "last" do
        it "returns nil" do
          expect(none.last).to be_nil
        end
      end

      context "each" do
        it "yields no records" do
          expect { |b| none.each(&b) }.not_to yield_control
        end
      end

      context "to_a" do
        it "returns empty array" do
          expect(none.to_a).to eq([])
        end
      end

      context "pluck" do
        it "returns empty array" do
          expect(none.pluck(:id)).to eq([])
        end
      end

      context "find_by_pages" do
        it "yields no pages" do
          expect { |b| none.find_by_pages(&b) }.not_to yield_control
        end
      end

      context "items" do
        it "returns no raw items" do
          expect(none.send(:items).to_a).to eq([])
        end
      end

      context "pages" do
        it "returns no pages" do
          expect(none.send(:pages).to_a).to eq([])
        end
      end

      context "delete_all" do
        it "deletes no records" do
          none.delete_all
          expect(ActivityNotification::Notification.all.to_a).to eq([@notification])
        end
      end

      context "destroy_all" do
        it "deletes no records" do
          expect(none.destroy_all).to be_nil
          expect(ActivityNotification::Notification.all.to_a).to eq([@notification])
        end
      end

      context "update_all" do
        it "updates no records" do
          none.update_all(opened_at: Time.current)
          expect(ActivityNotification::Notification.find(@notification.id).opened_at).to be_nil
        end
      end
    end

    context "empty?" do
      it "returns true" do
        expect(none.empty?).to be_truthy
      end
    end
  end

  describe ActivityNotification::DynamoidExtension do
    context "delete_all" do
      it "deletes all records" do
        create(:notification)
        ActivityNotification::Notification.delete_all
        expect(ActivityNotification::Notification.count).to eq(0)
      end

      it "waits for the table deletion before re-creating the table" do
        table_name = ActivityNotification::Notification.table_name
        expect(Dynamoid.adapter).to receive(:delete_table).with(table_name, sync: true).ordered.and_call_original
        expect(Dynamoid.adapter).to receive(:create_table).with(table_name, anything, hash_including(sync: true)).ordered.and_call_original
        ActivityNotification::Notification.delete_all
      end
    end
  end

  describe ActivityNotification::Notification do
    describe ".group_member_exists?" do
      before do
        @owner = create(:notification)
        @single = create(:notification)
      end

      it "returns false for empty notifications" do
        expect(ActivityNotification::Notification.group_member_exists?([])).to be_falsey
      end

      it "returns false when the notifications have no group members" do
        expect(ActivityNotification::Notification.group_member_exists?([@owner, @single])).to be_falsey
      end

      it "returns true when one of the notifications has group members" do
        create(:notification, group_owner: @owner)
        expect(ActivityNotification::Notification.group_member_exists?([@single, @owner])).to be_truthy
      end

      it "selects group members of the owner ids with group_members_of_owner_ids_only" do
        member = create(:notification, group_owner: @owner)
        expect(ActivityNotification::Notification.group_members_of_owner_ids_only([@owner.id]).to_a).to eq([member])
        expect(ActivityNotification::Notification.group_members_of_owner_ids_only([@owner.id]).exists?).to be_truthy
        expect(ActivityNotification::Notification.group_members_of_owner_ids_only([@single.id]).exists?).to be_falsey
      end

      it "queries the group owner index without scanning the table" do
        expect(Dynamoid.adapter).not_to receive(:scan)
        expect(Dynamoid.adapter).not_to receive(:scan_count)
        ActivityNotification::Notification.group_member_exists?([@owner, @single])
      end
    end
  end

  describe Dynamoid::Criteria::Chain do
    let(:chain) { ActivityNotification::Notification.scan_index_forward(true) }

    context "serializable_hash" do
      it "returns array of serializable hashes of the records" do
        notification = create(:notification)
        expect(chain.serializable_hash(only: [:id])).to eq([{ "id" => notification.id }])
      end
    end

    it "is a Dynamoid::Criteria::None" do
      expect(chain).to be_a(Dynamoid::Criteria::Chain)
    end

    context "none" do
      it "returns Dynamoid::Criteria::None" do
        expect(chain.none).to be_a(Dynamoid::Criteria::None)
      end
    end

    context "limit" do
      before do
        create(:notification)
        create(:notification)
      end

      it "returns limited records by record_limit" do
        expect(chain.count).to eq(2)
        expect(chain.limit(1).count).to eq(1)
      end
    end

    context "exists?" do
      it "returns false when the record does not exist" do
        expect(chain.exists?).to be_falsy
      end

      it "returns true when the record exists" do
        create(:notification)
        expect(chain.exists?).to be_truthy
      end
    end

    context "size" do
      it "returns same value as count" do
        expect(chain.count).to eq(0)
        expect(chain.size).to  eq(0)
        create(:notification)
        expect(chain.count).to eq(1)
        expect(chain.size).to  eq(1)
      end
    end

    context "update_all" do
      before do
        create(:notification)
        create(:notification)
      end

      it "updates all records" do
        expect(ActivityNotification::Notification.where(key: "default.default").count).to eq(2)
        expect(ActivityNotification::Notification.where(key: "updated.all").count).to     eq(0)
        chain.update_all(key: "updated.all")
        expect(ActivityNotification::Notification.where(key: "default.default").count).to eq(0)
        expect(ActivityNotification::Notification.where(key: "updated.all").count).to     eq(2)
      end
    end
  end
end