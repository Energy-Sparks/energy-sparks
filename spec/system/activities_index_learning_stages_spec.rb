# frozen_string_literal: true

require 'rails_helper'

describe 'activities index learning stage filter' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:key_stage_one) do
      create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: :england, position: 1,
                              lower_age: 5, upper_age: 7)
    end
    let(:key_stage_two) do
      create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england, position: 2,
                              lower_age: 7, upper_age: 11)
    end
    let(:key_stage_three) do
      create(:learning_stage, name: 'Key Stage 3', abbreviation: 'KS3', country: :england, position: 3,
                              lower_age: 11, upper_age: 14)
    end
    let(:welsh_stage) do
      create(:learning_stage, name: 'Progression Step 1', abbreviation: 'PS1', country: :wales,
                              lower_age: 3, upper_age: 5)
    end

    # The activity cards also show stage badges, so click the filter itself
    # No JavaScript in these specs, so submit the form with its Apply button
    let(:stages_by_abbreviation) do
      { 'KS1' => key_stage_one, 'KS2' => key_stage_two, 'KS3' => key_stage_three }
    end

    let(:click_stage) do
      lambda do |abbreviation|
        check "activities-learning-stage-#{stages_by_abbreviation.fetch(abbreviation).id}"
        within('#activities-learning-stages-form') { find('input[type=submit]').click }
      end
    end

    before do
      create(:activity_type, name: 'KS1 activity', activity_category: category,
                             learning_stages: [key_stage_one])
      create(:activity_type, name: 'KS2 activity', activity_category: category,
                             learning_stages: [key_stage_two])
      create(:activity_type, name: 'KS3 activity', activity_category: category,
                             learning_stages: [key_stage_three])
      create(:activity_type, name: 'Multi stage activity', activity_category: category,
                             learning_stages: [key_stage_one, key_stage_three])
      visit activities_path(layout: 'full')
    end

    it 'shows the stages for the selected country only' do
      expect(page).to have_css('label.activities-tile', text: 'Key Stage 1')
      expect(page).to have_css('label.activities-tile', text: 'Key Stage 2')
      expect(page).to have_css('label.activities-tile', text: 'Key Stage 3')
      expect(page).to have_no_css('label.activities-tile', text: 'Progression Step 1')
    end

    it 'shows the full name with the age range underneath' do
      expect(page).to have_css('label.activities-tile', text: 'Key Stage 1')
      expect(page).to have_css('label.activities-tile', text: 'Ages 5–7')
    end

    it 'labels the stage tiles as what the school is looking for' do
      visit activities_path(layout: 'full')

      expect(page).to have_css('h4', text: 'Suitable for…')
    end

    it 'shows an age range under each stage' do
      expect(page).to have_css('label.activities-tile', text: 'Ages 5–7')
      expect(page).to have_css('label.activities-tile', text: 'Ages 7–11')
    end

    it 'shows all activities with no stage selected' do
      expect(page).to have_text('KS1 activity')
      expect(page).to have_text('KS2 activity')
      expect(page).to have_text('KS3 activity')
    end

    context 'when a stage is selected' do
      before { click_stage.call('KS1') }

      it 'filters to that stage' do
        expect(page).to have_text('KS1 activity')
        expect(page).to have_text('Multi stage activity')
        expect(page).to have_no_text('KS2 activity')
        expect(page).to have_no_text('KS3 activity')
      end

      it 'marks the stage as pressed' do
        expect(page).to have_checked_field("activities-learning-stage-#{key_stage_one.id}")
      end

      it 'keeps the stage when sorting' do
        select 'Z–A', from: 'sort'

        expect(page).to have_text('KS1 activity')
        expect(page).to have_no_text('KS2 activity')
      end

      context 'and a second stage is added' do
        before { click_stage.call('KS3') }

        it 'shows activities for both stages' do
          expect(page).to have_text('KS1 activity')
          expect(page).to have_text('KS3 activity')
          expect(page).to have_text('Multi stage activity')
          expect(page).to have_no_text('KS2 activity')
        end

        it 'keeps both stages pressed' do
          expect(page).to have_checked_field("activities-learning-stage-#{key_stage_one.id}")
          expect(page).to have_checked_field("activities-learning-stage-#{key_stage_three.id}")
        end

        it 'does not duplicate activities matching both stages' do
          expect(page).to have_css('#tasks .card', text: 'Multi stage activity', count: 1)
        end
      end

      context 'and the same stage is unticked' do
        before do
          uncheck "activities-learning-stage-#{key_stage_one.id}"
          within('#activities-learning-stages-form') { find('input[type=submit]').click }
        end

        it 'clears the filter' do
          expect(page).to have_text('KS2 activity')
          expect(page).to have_no_checked_field("activities-learning-stage-#{key_stage_one.id}")
        end
      end
    end

    context 'when changing country' do
      before do
        click_stage.call('KS1')
        within('#activities-country-form') do
          find('label[for="activities-country-wales"]').click
          find('input[type=submit]').click
        end
      end

      it 'drops stages from the previous country' do
        expect(page).to have_no_checked_field("activities-learning-stage-#{key_stage_one.id}")
        expect(page).to have_text('KS2 activity')
      end
    end

    context 'with stale stage ids in the url' do
      before do
        visit activities_path(layout: 'full', learning_stages: [key_stage_two.id, welsh_stage.id])
      end

      it 'ignores stages that do not belong to the country' do
        expect(page).to have_text('KS2 activity')
        expect(page).to have_no_text('KS1 activity')
      end
    end
  end
end
