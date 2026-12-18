# frozen_string_literal: true

require 'rails_helper'

describe 'activities index' do
  # These exercise the no-JavaScript path, so forms are submitted with their
  # Apply button rather than relying on the auto-submit script.
  context 'with the activities index feature', with_feature: :activities_index do
    let!(:activity) { create(:activity_type, name: 'Activity one') }
    let!(:action) { create(:intervention_type, name: 'Action one') }

    before do
      visit activities_path
    end

    it 'shows the page header and counts' do
      expect(page).to have_css('h1', text: 'Find an activity or action')
      expect(page).to have_text('Choose from 1 educational activities and 1 school actions')
    end

    it 'offers the task types as a single choice' do
      expect(page).to have_checked_field('Educational activities')
      expect(page).to have_no_checked_field('School actions')
      expect(page).to have_text('Educational activities')
      expect(page).to have_text('School actions')
    end

    context 'when Educational activities is selected' do
      it 'shows the results count and activity cards' do
        expect(page).to have_text('1 educational activity found')
        expect(page).to have_text(activity.name)
        expect(page).to have_no_text(action.name)
      end
    end

    context 'when School actions is selected' do
      it 'shows action cards when the action filter is selected' do
        within('#activities-task-type-form') do
          find('label.forms-filter-button', text: 'School actions').click
          find('input[type=submit]').click
        end

        expect(page).to have_text('1 school action found')
        expect(page).to have_text(action.name)
        expect(page).to have_no_text(activity.name)
      end
    end
  end

  context 'without the activities index feature', without_feature: :activities_index do
    before { visit activities_path }

    it 'redirects to the home page' do
      expect(page).to have_current_path(root_path)
    end
  end
end
