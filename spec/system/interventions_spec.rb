# frozen_string_literal: true

require 'rails_helper'

describe 'viewing and recording action' do
  before do
    SiteSettings.create!(audit_activities_bonus_points: 50)
    SiteSettings.current.update(photo_bonus_points:)
    create(:national_calendar, :with_academic_years, title: 'England and Wales')
  end

  let(:title)       { 'Changed boiler' }
  let(:summary)     { 'Old boiler bad, new boiler good' }
  let(:description) { 'How to change your boiler' }
  let(:photo_bonus_points) { nil }
  let!(:intervention_type) { create(:intervention_type, name: title, summary:, description:) }
  let!(:programme) {}

  let(:calendar) { create(:calendar, :with_previous_and_next_academic_years) }
  let!(:scoreboard) { create(:scoreboard, academic_year_calendar: calendar) }
  let(:school) { create_active_school(scoreboard:, template_calendar: calendar) }

  let!(:setup_data) {}

  # rubocop:disable RSpecRails/TravelAround
  around do |example|
    travel_to Date.new(2026, 4, 1) do
      example.run
    end
  end
  # rubocop:enable RSpecRails/TravelAround

  context 'as a public user' do
    it 'there is a top-level navigation item' do
      visit root_path
      expect(page).to have_link('Actions', href: intervention_type_groups_path)
    end

    context 'viewing an action' do
      before do
        visit intervention_type_path(intervention_type)
      end

      it 'displays title' do
        expect(page).to have_text(title)
      end

      it 'displays score' do
        expect(page).to have_text("#{intervention_type.score} points")
      end

      it 'displays description' do
        expect(page).to have_text(intervention_type.description.to_plain_text)
        expect(page).to have_text(intervention_type.summary)
      end

      it 'displays navigation' do
        expect(page).to have_link "View #{intervention_type.category.intervention_types.count} action in this category"
      end

      it 'displays resource links' do
        expect(page).to have_text(intervention_type.download_links.to_plain_text)
      end

      it 'displays prompt to login' do
        expect(page).to have_text('Are you an Energy Sparks user?')
        expect(page).to have_link('Record this action')
      end
    end

    context 'when logging in to record' do
      let!(:staff) { create(:staff, school:) }

      before do
        visit intervention_type_path(intervention_type)
      end

      it 'redirects back to intervention after login' do
        click_on 'Record this action'
        fill_in 'Email', with: staff.email
        fill_in 'Password', with: staff.password
        within '#staff' do
          click_on 'Sign in'
        end
        expect(page).to have_text(intervention_type.name)
        expect(page).to have_text("Complete this action to score your school #{intervention_type.score} points!")
      end
    end
  end

  shared_examples 'a group user recording actions' do
    before do
      sign_in(group_user)
      visit intervention_type_path(intervention_type)
    end

    context 'viewing an intervention type' do
      it 'sees prompt to record it' do
        expect(page).to have_text("Complete this action on behalf of a school to score #{intervention_type.score} points!")
        expect(page).to have_button('Record this action')
      end

      it 'redirects to new intervention recording page' do
        select other_school.name, from: :school_id
        click_on 'Record this action'
        expect(page).to have_text('Record an energy saving action for your school')
        expect(page).to have_text(other_school.name)
      end
    end

    context 'recording an intervention' do
      before do
        select other_school.name, from: :school_id
        click_on 'Record this action'
        fill_in :observation_at, with: Time.zone.today.strftime('%d/%m/%Y')
        fill_in_trix with: 'description'
        click_on 'Record action'
      end

      it 'associates intervention with correct school from group' do
        expect(page).to have_text('Congratulations!')
        expect(other_school.observations.count).to eq(1)
        expect(other_school.observations.first.at).to eq(Time.zone.today)
        expect(other_school.observations.first.created_by).to eq(group_user)
      end
    end

    context 'when school is not in group' do
      let(:school_not_in_group) { create(:school) }

      it 'does not allow recording an intervention' do
        visit new_school_intervention_path(school_not_in_group, intervention_type_id: intervention_type.id)
        expect(page).to have_text('You are not authorized to access this page')
        expect(page).to have_no_button('Record action')
      end
    end
  end

  context 'as a group admin' do
    let!(:group_user) { create(:group_admin) }
    let!(:school) { create(:school, school_group: group_user.school_group) }
    let!(:other_school) { create(:school, school_group: group_user.school_group) }

    it_behaves_like 'a group user recording actions'
  end

  context 'as a group manager' do
    let!(:group_user) { create(:group_manager) }
    let!(:school) { create(:school, :with_school_group, :with_project, scoreboard:, group: group_user.school_group) }
    let!(:other_school) { create(:school, :with_school_group, :with_project, group: group_user.school_group) }

    it_behaves_like 'a group user recording actions'
  end

  context 'as a school admin with cluster schools' do
    let!(:other_school) { create_active_school(scoreboard:, template_calendar: calendar) }
    let(:school_admin) { create(:school_admin, school:, cluster_schools: [other_school]) }

    before do
      sign_in(school_admin)
      visit intervention_type_path(intervention_type)
    end

    context 'viewing an action' do
      it 'shows prompt to select a school' do
        expect(page).to have_text("Complete this action on behalf of a school to score #{intervention_type.score} points!")
        expect(page).to have_button('Record this action')
      end

      context 'when a selecting a school' do
        before do
          select other_school.name, from: :school_id
          click_on 'Record this action'
        end

        it 'redirects to the new action recording page for the selected school' do
          expect(page).to have_text('Record an energy saving action for your school')
          expect(page).to have_text(other_school.name)
        end
      end
    end

    context 'when recording an action' do
      before do
        select other_school.name, from: :school_id
        click_on 'Record this action'
        fill_in :observation_at, with: Time.zone.today.strftime('%d/%m/%Y')
        fill_in_trix with: 'description'
      end

      it 'records the action for the selected cluster school' do
        expect { click_on 'Record action' }.to change(other_school.observations, :count).by(1)
        expect(page).to have_text('Congratulations!')
        expect(other_school.observations.first.created_by).to eq(school_admin)
      end
    end
  end

  context 'as an admin' do
    let(:admin)       { create(:admin) }
    let!(:school_1)   { create(:school) }
    let!(:school_2)   { create(:school) }

    before do
      sign_in(admin)
      visit intervention_type_path(intervention_type)
    end

    context 'viewing an intervention type' do
      it 'sees prompt to record it' do
        expect(page).to have_text("Complete this action on behalf of a school to score #{intervention_type.score} points!")
        expect(page).to have_button('Record this action')
      end

      it 'redirects to new activity recording page' do
        select school_1.name, from: :school_id
        click_on 'Record this action'
        expect(page).to have_text('Record an energy saving action for your school')
        expect(page).to have_text(school_1.name)
      end
    end
  end

  context 'as a school admin' do
    let!(:school_admin)       { create(:school_admin, school:) }

    before do
      sign_in(school_admin)
      visit intervention_type_path(intervention_type)
    end

    context 'viewing an action' do
      it 'does not see prompt to login' do
        expect(page).to have_no_link('Sign in to record action')
      end

      it 'sees prompt to record it' do
        expect(page).to have_text("Complete this action to score your school #{intervention_type.score} points!")
        expect(page).to have_link('Record this action')
      end
    end

    context 'viewing a previously recorded action' do
      let!(:observation) { create(:observation, :intervention, intervention_type:, school:) }

      before do
        refresh
      end

      it 'sees previous records' do
        expect(page).to have_text('Action previously completed')
        expect(page).to have_text('once')
      end

      it 'links to the intervention' do
        expect(page).to have_link(href: school_intervention_path(school, observation))
      end

      context 'when there is no description' do
        let!(:observation) { create(:observation, :intervention, intervention_type:, school:, description: '') }

        before do
          visit school_intervention_path(school, observation)
        end

        it 'shows prompt to add detail' do
          expect(page).to have_text(I18n.t('activities.form.tell_us_more_label'))
          expect(page).to have_link(I18n.t('activities.actions.edit'),
                                    href: edit_school_intervention_path(school, observation))
        end
      end

      context 'when there is a pupil count' do
        let!(:observation) { create(:observation, :intervention, intervention_type:, school:, pupil_count: 27) }

        before do
          visit school_intervention_path(school, observation)
        end

        it { expect(page).to have_text(I18n.t('common.pupil_count', count: observation.pupil_count)) }
      end
    end

    context 'when requesting an incorrect url' do
      let!(:observation) { create(:observation, :activity, school:, activity: create(:activity, school:)) }

      it 'redirects to activity' do
        visit school_intervention_path(school, observation.id)
      end
    end

    context 'when recording an action' do
      let(:today) { Time.zone.today }

      before do
        click_on 'Record this action'
      end

      it 'shows score and threshold' do
        expect(page).to have_text('Completing this action up to 10 times this academic year will earn you 30 points')
      end

      it 'links to help page' do
        expect(page).to have_link('See our Help pages for full guidance on using photographs',
                                  href: category_page_path('engaging-the-school-community', 'energy-saving-actions',
                                                           anchor: 'sharing-photographs-of-your-actions'))
      end

      context "when time isn't provided" do
        before do
          fill_in 'observation_at', with: ''
          click_on 'Record action'
        end

        it { expect(page).to have_text("can't be blank") }
      end

      context 'when school has an audit' do # needed for task_completed page to show audit prompt
        let!(:audit) { create(:audit, :with_todos, school:) }

        context 'when time is in previous academic year' do
          before do
            fill_in 'observation_at', with: 2.years.ago # points are not scored for actions in previous aademic year
            fill_in_trix with: 'We changed to a more efficient boiler'
            click_on 'Record action'
          end

          it 'observation has 0 points' do
            observation = school.observations.intervention.first
            expect(observation.points).to be_zero
          end

          it_behaves_like 'a task completed page', points: 0, task_type: :action
          it_behaves_like 'a task completed page with programme complete message', task_type: :action
        end

        context 'when time is in a future academic year' do
          let(:next_academic_year) { school.current_academic_year.next_year }
          let(:future_date) { next_academic_year.start_date + 1.day }

          before do
            school.update(calendar: create(:calendar, :with_previous_and_next_academic_years))
            refresh

            fill_in 'observation_at', with: future_date.strftime('%d/%m/%Y')
            fill_in_trix with: 'We changed to a more efficient boiler'
            click_on 'Record action'
          end

          it_behaves_like 'a task completed page', points: 30, task_type: :action do
            let(:future_academic_year) { next_academic_year.title }
          end
        end

        context 'when time is this academic year' do
          before do
            fill_in 'observation_at', with: today.strftime('%d/%m/%Y')
            fill_in_trix with: 'We changed to a more efficient boiler'
            fill_in 'How many pupils were involved in this activity?', with: 3
            click_on 'Record action'
          end

          it 'creates observation' do
            observation = school.observations.intervention.first
            expect(observation.intervention_type).to eq(intervention_type)
            expect(observation.points).to eq(intervention_type.score)
            expect(observation.at.to_date).to eq(today)
            expect(observation.created_by).to eq(school_admin)
          end

          it_behaves_like 'a task completed page', points: 30, task_type: :action
          it_behaves_like 'a task completed page with programme complete message', task_type: :action

          context 'when viewing action' do
            before do
              click_on 'View your action'
            end

            it 'displays action' do
              expect(page).to have_text('We changed to a more efficient boiler')
            end
          end
        end
      end

      context 'showing photobonus points message' do
        context 'site settings photo_bonus_points is nil' do
          let(:photo_bonus_points) { nil }

          it { expect(page).to have_no_text('Adding a photo to document your action can score you') }
        end

        context 'site settings photo_bonus_points is set' do
          let(:photo_bonus_points) { 5 }

          it { expect(page).to have_text('Adding a photo to document your action can score you 5 bonus points') }
        end

        context 'site settings photo_bonus_points is 0' do
          let(:photo_bonus_points) { 0 }

          it { expect(page).to have_no_text('Adding a photo to document your action can score you') }
        end
      end

      context 'photo is provided' do
        let(:photo_bonus_points) { 5 }

        it 'adds photo bonus' do
          fill_in 'observation_at', with: today
          fill_in_trix with: content_with_attachment
          click_on 'Record action'
          expect(page).to have_text("You've just scored #{intervention_type.score + photo_bonus_points} points")
        end
      end

      context 'on the podium' do
        let!(:other_school) { create(:school, :with_points, score_points: 40, scoreboard:) }
        let!(:time) { today }

        before do
          fill_in 'observation_at', with: time.strftime('%d/%m/%Y')
          fill_in 'How many pupils were involved in this activity?', with: 3
          fill_in_trix with: 'We changed to a more efficient boiler'
          click_on 'Record action'
        end

        context '0 points' do
          let(:time) { today - 2.years }

          it 'records action' do
            expect(page).to have_text("Congratulations! We've recorded your action")
          end
        end

        context 'in first place' do
          let(:school) { create(:school, :with_points, score_points: 20, scoreboard:) }

          it 'records action' do
            expect(page).to have_text("Congratulations! You've just scored #{intervention_type.score} points")
            expect(page).to have_text('You are in 1st place')
          end
        end

        context 'in second place' do
          let(:school) { create(:school, :with_points, score_points: 5, scoreboard:) }

          it 'records action' do
            expect(page).to have_text("Congratulations! You've just scored #{intervention_type.score} points")
            expect(page).to have_text('You are in 2nd place')
          end
        end
      end

      context 'with previous recordings' do
        before do
          create_list(:observation, 10, :intervention, intervention_type:, school:)
          refresh
        end

        it 'shows message about exceeded threshold' do
          expect(page).to have_text('You have already completed this action 10 times this academic year. You will not score additional points for recording it')
        end
      end

      context 'with a previous recording on the same date', :js do
        let!(:existing_activity) { create(:observation, :intervention, intervention_type:, school:, at: today) }

        before do
          fill_in 'observation_at', with: ''  # needed due to interaction with tempus dominus date picker
          fill_in 'observation_at', with: today.strftime('%d/%m/%Y')
        end

        it 'shows duplicate warning' do
          expect(page).to have_text(I18n.t('interventions.form.duplicate_warning'))
        end

        it 'updates button text' do
          expect(page).to have_button(I18n.t('interventions.form.record_duplicate_action'))
        end

        it 'shows link to existing action' do
          expect(page).to have_link('view action', href: school_intervention_path(school, existing_activity))
        end
      end

      context 'with a previous recording on the same date but different intervention type', :js do
        let!(:other_intervention_type) { create(:intervention_type, name: 'Other action') }
        let!(:existing_activity) do
          create(:observation, :intervention, intervention_type: other_intervention_type, school:, at: today)
        end

        before do
          fill_in 'observation_at', with: ''  # needed due to interaction with tempus dominus date picker
          fill_in 'observation_at', with: today.strftime('%d/%m/%Y')
        end

        it 'does not show duplicate warning' do
          expect(page).to have_no_text(I18n.t('interventions.form.duplicate_warning'))
        end

        it 'does not update button text' do
          expect(page).to have_button(I18n.t('interventions.form.record_action'))
        end
      end
    end

    context 'editing an action' do
      let!(:observation) { create(:observation, :intervention, intervention_type:, school:) }

      it 'can be updated' do
        visit school_path(school)
        click_on 'All activities'

        within '.application' do
          click_on 'Edit'
        end

        new_date = Time.zone.today - 1.day

        fill_in_trix with: 'We changed to a more efficient boiler'
        fill_in 'observation_at', with: new_date.strftime('%d/%m/%Y'), visible: false

        click_on 'Update action'

        observation.reload
        expect(observation.at.to_date).to eq(new_date)
        expect(observation.updated_by).to eq(school_admin)

        click_on 'Changed boiler'
        expect(page).to have_text('We changed to a more efficient boiler')
      end

      it 'can be deleted' do
        visit school_path(school)
        click_on 'All activities'
        expect do
          click_on 'Delete'
        end.to change(Observation, :count).from(1).to(0)
      end
    end
  end
end
