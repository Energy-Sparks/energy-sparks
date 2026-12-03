# frozen_string_literal: true

require 'rails_helper'

describe 'activities index' do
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

    it 'shows the task type filters' do
      expect(page).to have_link(href: activities_path(task_type: 'activity', sort: 'name_asc', country: 'england'))
      expect(page).to have_link(href: activities_path(task_type: 'action', sort: 'name_asc', country: 'england'))
      expect(page).to have_text('Educational activities')
      expect(page).to have_text('School actions')
    end

    context 'when Educational activities is selected' do
      before { click_on 'Educational activities' }

      it 'shows the results count and activity cards' do
        expect(page).to have_text('1 educational activity found')
        expect(page).to have_text(activity.name)
        expect(page).to have_no_text(action.name)
      end
    end

    context 'when School actions is selected' do
      before { click_on 'School actions' }

      it 'shows action cards when the action filter is selected' do
        expect(page).to have_text('1 school action found')
        expect(page).to have_text(action.name)
        expect(page).to have_no_text(activity.name)
      end
    end
  end

  context 'without the activities index feature', without_feature: :activities_index do
    it 'redirects to the home page' do
      visit activities_path

      expect(page).to have_current_path(root_path)
    end
  end
end
