# frozen_string_literal: true

require 'rails_helper'

# Actions are classified by focus rather than by topic or aim, so the explore
# filters offer the focus list instead when the task type is an action.
describe 'activities index action focus filter' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:heating) { create(:label, label_type: :focus, name: 'Heating') }
    let(:lighting) { create(:label, label_type: :focus, name: 'Lighting') }
    let(:topic) { create(:label, label_type: :topic, name: 'A topic') }
    let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }

    before do
      create(:intervention_type, name: 'Boiler heating upgrade', focuses: [heating])
      create(:intervention_type, name: 'LED lighting swap', focuses: [lighting])
    end

    it 'offers focus in place of topic, aim and refine results' do
      visit activities_path(layout: 'full', task_type: 'action')

      expect(page).to have_text('2 school actions found')
      expect(page).to have_css('#activities-explore-filters', text: 'I want to focus on…')
      expect(page).to have_css('.form-check', text: 'Heating')
      expect(page).to have_css('.form-check', text: 'Lighting')
      expect(page).to have_no_text('Refine results')
    end

    it 'does not offer activity classifications' do
      visit activities_path(layout: 'full', task_type: 'action')

      expect(page).to have_text('2 school actions found')
      expect(page).to have_no_text('I want to explore by')
      expect(page).to have_no_css('.form-check', text: topic.name)
      expect(page).to have_no_css('.form-check', text: duration.name)
      expect(page).to have_no_field('country', visible: :visible)
    end

    it 'filters the actions by the chosen focus' do
      visit activities_path(layout: 'full', task_type: 'action')

      within('#activities-label-form') do
        choose 'Heating'
        find('input[type=submit]').click
      end

      expect(page).to have_text('1 school action found')
      expect(page).to have_text('Boiler heating upgrade')
      expect(page).to have_no_text('LED lighting swap')
      expect(page).to have_current_path(/focus=/)
      expect(page).to have_checked_field('Heating')
    end

    it 'shows a removable chip for the chosen focus' do
      visit activities_path(layout: 'full', task_type: 'action', focus: [heating.id])

      expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')

      find('#activities-selected-filters .btn', text: 'Heating').click

      expect(page).to have_text('2 school actions found')
      expect(page).to have_no_checked_field('Heating')
      expect(page).to have_current_path(/task_type=action/)
    end

    it 'offers focus after switching task type from activities' do
      visit activities_path(layout: 'full')

      within('#activities-task-type-form') do
        find('label.forms-filter-button', text: 'School actions').click
        find('input[type=submit]').click
      end

      expect(page).to have_text('2 school actions found')
      expect(page).to have_css('#activities-explore-filters', text: 'I want to focus on…')
      expect(page).to have_no_checked_field('A topic')
    end

    it 'offers only focus in the hybrid left filters' do
      visit activities_path(layout: 'hybrid', task_type: 'action')

      %w[Duration Subject Topic Aim].each do |heading|
        expect(page).to have_no_css('#activities-hybrid-filters a.nav-link', text: heading)
      end

      expect(page).to have_css('#activities-hybrid-filters a.nav-link', text: 'Focus')
      expect(page).to have_css("#activities-hybrid-focus-#{heating.id}")
    end

    it 'filters the actions by focus in the compact layout' do
      visit activities_path(layout: 'compact', task_type: 'action')

      expect(page).to have_css('#activities-compact-filters', text: 'Focus')

      within('#activities-compact-focus-form') do
        choose "activities-compact-focus-#{lighting.id}"
        find('input[type=submit]', visible: :all).click
      end

      expect(page).to have_current_path(/layout=compact.*focus=/)
      expect(page).to have_text('1 school action found')
      expect(page).to have_text('LED lighting swap')
      expect(page).to have_no_text('Boiler heating upgrade')
    end
  end
end
