# frozen_string_literal: true

require 'rails_helper'

# The task type cards are a radio form on both pages. Without the filter script
# the radios do not submit and the Apply fallback stays visible, so this covers
# switching away from activities and back again.
describe 'activities index task type switch' do
  context 'with the activities index feature', :js, with_feature: :activities_index do
    let(:select_task_type) do
      lambda do |label|
        within('#activities-task-type-form') do
          find('label.forms-filter-button', text: label).click
        end
      end
    end

    let(:initial_path) { activities_path }

    before do
      create(:activity_type, name: 'An activity')
      create(:intervention_type, name: 'An action')
      visit initial_path
    end

    it 'switches to actions without showing the apply fallback' do
      select_task_type.call('School actions')

      expect(page).to have_text('1 school action found')
      expect(page).to have_current_path(/task_type=action/)
      expect(page).to have_no_field('commit', visible: :visible)
    end

    it 'switches back from actions to activities' do
      select_task_type.call('School actions')
      select_task_type.call('Educational activities')

      expect(page).to have_text('1 educational activity found')
      expect(page).to have_current_path(/task_type=activity/)
    end

    it 'shows the selected task type as checked' do
      select_task_type.call('School actions')

      expect(page).to have_checked_field('School actions')
      expect(page).to have_no_checked_field('Educational activities')
    end

    context 'when a search is active' do
      let(:initial_path) { activities_path(search: 'Heating') }

      it 'clears the search when switching task type' do
        select_task_type.call('School actions')

        expect(page).to have_current_path(/task_type=action/)
        expect(page).to have_no_current_path(/search=/)
        expect(page).to have_field('activities-search', with: '')
      end
    end

    context 'when a list view is selected' do
      let(:initial_path) { activities_path(view_style: 'list') }

      before { select_task_type.call('School actions') }

      it 'keeps the view style when switching task type' do
        expect(page).to have_current_path(/task_type=action/)
        expect(page).to have_current_path(/view_style=list/)
        expect(page).to have_css('.list-view')
      end
    end

    context 'when a compact view is selected' do
      let(:initial_path) { activities_path(view_style: 'compact') }

      before { select_task_type.call('School actions') }

      it 'keeps the view style when switching task type' do
        expect(page).to have_current_path(/task_type=action/)
        expect(page).to have_current_path(/view_style=compact/)
        expect(page).to have_css('.compact-view')
      end
    end
  end

  context 'without javascript', with_feature: :activities_index do
    before do
      create(:activity_type, name: 'An activity')
      create(:intervention_type, name: 'An action')
      visit activities_path
    end

    it 'switches task type using the apply button' do
      within('#activities-task-type-form') do
        find('label.forms-filter-button', text: 'School actions').click
        find('input[type=submit]').click
      end

      expect(page).to have_text('1 school action found')
    end
  end
end
