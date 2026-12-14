# frozen_string_literal: true

require 'rails_helper'

# rubocop:disable RSpec/MultipleMemoizedHelpers
describe Schools::Remover, :schools, type: :service do
  include ActiveJob::TestHelper
  include EmailHelpers

  let(:school)                   { create(:school, visible: false, number_of_pupils: 12) }
  let(:visible_school)           { create(:school, visible: true, number_of_pupils: 12) }

  let!(:school_admin)            { create(:school_admin, school: school) }
  let!(:school_admin_user)       { create(:school_admin, school: school) }
  let!(:staff_user)              { create(:staff, school: school) }

  let!(:electricity_meter)       { create(:electricity_meter_with_validated_reading, school: school) }
  let!(:gas_meter)               { create(:gas_meter, :with_unvalidated_readings, school: school) }
  let!(:electricity_meter_issue) { create(:issue, school: school) }
  let!(:gas_meter_issue)         { create(:issue, school: school) }

  let(:archive) { false }
  let(:service) { described_class.new(school, archive: archive) }

  before do
    stub_env(SEND_AUTOMATED_EMAILS: 'true')
    create(:contact_with_name_email_phone, school: school, user: school_admin)
    create(:pupil, school: school)
    create(:issue, school: school)
    electricity_meter_issue.meters << electricity_meter
    electricity_meter_issue.save!
    gas_meter_issue.meters << gas_meter
    gas_meter_issue.save!
  end

  describe '#users_ready?' do
    context 'with all access locked all users' do
      before { school.users.each(&:disable!) }

      it 'returns true' do
        expect(visible_school.cluster_users.count).to eq(0)
        expect(school.users.count).to eq(4)
        expect(school.users.count(&:active?)).to eq(0)
        expect(service.users_ready?).to be(true)
      end
    end

    context 'with at least 1 access unlocked user' do
      before do
        school.users.each(&:disable!)
        school.users.first.enable!
      end

      it 'returns false' do
        expect(visible_school.cluster_users.count).to eq(0)
        expect(school.users.count).to eq(4)
        expect(school.users.count(&:active?)).to eq(1)
        expect(service.users_ready?).to be(false)
      end
    end

    context 'with all access locked users except one which is associated with another school' do
      before do
        school.users.each(&:disable!)
        school.users.first.enable!
        school.users.first.add_cluster_school(visible_school)
      end

      it 'returns true' do
        expect(visible_school.cluster_users.count).to eq(1)
        expect(school.users.count).to eq(4)
        expect(school.users.count(&:active?)).to eq(1)
        expect(service.users_ready?).to be(true)
      end
    end

    context 'with two access locked users & two unlocked users, only one of which is associated with another school' do
      before do
        school.users.each(&:disable!)
        school.users.first.enable!
        school.users.second.enable!
        school.users.first.add_cluster_school(visible_school)
      end

      it 'returns true' do
        expect(visible_school.cluster_users.count).to eq(1)
        expect(school.users.count).to eq(4)
        expect(school.users.count(&:active?)).to eq(2)
        expect(service.users_ready?).to be(false)
      end
    end
  end

  describe '#remove_school!' do
    context 'when archive flag is set to false (pure delete)' do
      context 'when a school is removed' do
        let!(:school_group) { create(:school_group) }
        let(:school) { create(:school, school_group: school_group, visible: false, number_of_pupils: 12) }

        it 'touches the group' do
          expect { service.remove_school! }.to(change { school_group.reload.updated_at })
        end
      end

      context 'when school is not visible' do
        before do
          service.remove_school!
        end

        it 'marks the school as inactive' do
          expect(school.active).to be_falsey
        end

        it 'sets process_data to false' do
          expect(school.process_data).to be_falsey
        end

        it 'sets the removal_date to today' do
          expect(school.removal_date).to eq(Time.zone.today)
        end

        it 'deletes any school meter or school issues' do
          expect(electricity_meter.issues.count).to eq 0
          expect(gas_meter.issues.count).to eq 0
          expect(school.issues.count).to eq 0
        end

        it 'sends no archived email' do
          perform_enqueued_jobs
          expect(ActionMailer::Base.deliveries.count).to eq(0)
        end
      end

      context 'when school is visible' do
        before do
          school.update(visible: true)
        end

        it 'raises error' do
          expect do
            service.remove_school!
          end.to raise_error(Schools::Remover::Error)
        end
      end
    end

    context 'when archive flag set true (archive - soft delete)' do
      let(:archive) { true }

      context 'when a school is removed' do
        let!(:school_group) { create(:school_group) }
        let(:school) { create(:school, school_group: school_group, visible: false, number_of_pupils: 12) }

        it 'touches the group' do
          expect { service.remove_school! }.to(change { school_group.reload.updated_at })
        end
      end

      context 'when school is not visible' do
        before do
          service.remove_school!
        end

        it 'marks the school as inactive' do
          expect(school.active).to be_falsey
        end

        it 'sets process_data to false' do
          expect(school.process_data).to be_falsey
        end

        it 'sets the removal_date to nil' do
          expect(school.removal_date).to be_nil
        end

        it 'sets the archived_date to today' do
          expect(school.archived_date).to eq(Time.zone.today)
        end

        it 'does not remove issues' do
          expect(electricity_meter.issues.count).to eq 1
          expect(gas_meter.issues.count).to eq 1
          expect(school.issues.count).to eq 3
        end

        it 'sends an archived email' do
          perform_enqueued_jobs
          email = ActionMailer::Base.deliveries.last
          expect(email.subject).to eq("#{school.name} has been archived on Energy Sparks")
          expect(email.to).to contain_exactly(school_admin.email, school_admin_user.email, staff_user.email)
          expect(EmailHelpers.bootstrap_email_body_to_markdown(email)).to eq(<<~EMAIL.chomp)
            # School archived

            #{school.name} has been archived on Energy Sparks. You will no longer be able to access the energy data insights or previously recorded activities for your school.

            Your account may have been archived because the school's funded use of Energy Sparks has ended and you have chosen not to pay for our services going forward. It could also be because you have not renewed a paid-for contract to use our online energy management tool.

            We would love to support your school again in future. You can view our current services and prices [here](http://localhost/product) or request to re-enrol your school by emailing [hello@energysparks.uk](mailto:hello@energysparks.uk).

            If you are subscribed to our newsletters, you will continue to receive these, but you can choose to opt-out using the unsubscribe link at the bottom of every newsletter.
          EMAIL
        end
      end

      context 'when school is visible' do
        before do
          school.update(visible: true)
        end

        it 'raises error' do
          expect do
            service.remove_school!
          end.to raise_error(Schools::Remover::Error)
        end
      end
    end
  end

  describe '#remove_users!' do
    let(:remove) { service.remove_users! }

    it 'locks the user accounts' do
      remove
      expect(school.users).to be_all(&:inactive?)
    end

    it 'removes alert contacts' do
      remove
      expect(Contact.count).to eq 0
    end

    context 'when archiving' do
      let(:archive) { true }

      it 'keeps the alert contacts' do
        remove
        expect(school.users).to be_all(&:inactive?)
        expect(Contact.count).to eq 1
      end
    end

    context 'when user is linked to other schools' do
      let(:other_school)  { create(:school) }

      before do
        school_admin.add_cluster_school(other_school)
        remove
      end

      it 'does not lock user and switches them to the other school' do
        school_admin.reload
        expect(school_admin).to be_active
        expect(school_admin.school).to eq(other_school)
      end
    end

    context 'when user is only linked to other archived or removed schools' do
      let(:other_school) { create(:school, :archived) }

      before do
        school_admin.add_cluster_school(other_school)
        remove
      end

      it 'locks the user account' do
        expect(school_admin.reload).to be_inactive
      end

      it 'removes alert contacts' do
        expect(Contact.count).to eq 0
      end

      context 'when archiving' do
        let(:archive) { true }

        it 'locks the user account' do
          expect(school_admin.reload).to be_inactive
        end

        it 'keeps the alert contacts' do
          expect(Contact.count).to eq 1
        end
      end
    end

    context 'when user is linked to a mix of active and inactive schools' do
      let(:archived_school) { create(:school, :archived) }
      let(:other_school) { create(:school) }

      before do
        school_admin.add_cluster_school(archived_school)
        school_admin.add_cluster_school(other_school)
        remove
      end

      it 'does not lock user and switches them to the active school' do
        school_admin.reload
        expect(school_admin).to be_active
        expect(school_admin.school).to eq(other_school)
      end
    end

    context 'when a user is not confirmed' do
      before { create(:school_admin, school: school, confirmed_at: nil) }

      it 'removes the unconfirmed user' do
        remove
        school.users.reload
        expect(school.users.count).to eq(4)
        expect(school.users).to be_all(&:inactive?)
      end
    end
  end

  describe '#remove_meters!' do
    before do
      service.remove_meters!
    end

    it 'deactivates the meters' do
      electricity_meter.reload
      expect(electricity_meter.active).to be false
      gas_meter.reload
      expect(gas_meter.active).to be false
    end

    it 'removes the validated data' do
      expect(AmrValidatedReading.count).to eq 0
    end

    it 'dissociates the unvalidated data' do
      expect(AmrDataFeedReading.first.meter).to be_nil
    end

    context 'when archive flag is set' do
      let(:archive) { true }

      it 'removes the validated data' do
        expect(AmrValidatedReading.count).to eq 0
      end

      it 'does not unlink the unvalidated data' do
        expect(AmrDataFeedReading.first.meter).not_to be_nil
      end
    end
  end

  # remove onboarding?
  # remove calendars?
end
# rubocop:enable RSpec/MultipleMemoizedHelpers
