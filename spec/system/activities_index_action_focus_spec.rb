# frozen_string_literal: true

require 'rails_helper'

# Actions are classified by focus rather than by topic or aim, so the sidebar
# offers the focus list instead when the task type is an action.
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

    it 'offers focus in the left filters' do
      visit activities_path(task_type: 'action')

      expect(page).to have_text('2 school actions found')
      expect(page).to have_text('I want to focus on…')
      expect(page).to have_css('#activities-hybrid-filters a.nav-link', text: 'Focus')
      expect(page).to have_css("#activities-hybrid-focus-#{heating.id}")
      expect(page).to have_css("#activities-hybrid-focus-#{lighting.id}")
    end

    it 'does not offer activity classifications' do
      visit activities_path(task_type: 'action')

      %w[Duration Subject Topic Aim].each do |heading|
        expect(page).to have_no_css('#activities-hybrid-filters a.nav-link', text: heading)
      end
      expect(page).to have_no_css('.form-check', text: topic.name)
      expect(page).to have_no_css('.form-check', text: duration.name)
    end

    it 'filters the actions by the chosen focus' do
      visit activities_path(task_type: 'action')

      within('#activities-focus-collapse') do
        find("#activities-hybrid-focus-#{heating.id}").check
        find('input[type=submit]').click
      end

      expect(page).to have_text('1 school action found')
      expect(page).to have_text('Boiler heating upgrade')
      expect(page).to have_no_text('LED lighting swap')
      expect(page).to have_current_path(/focus/)
      expect(find("#activities-hybrid-focus-#{heating.id}")).to be_checked
    end

    it 'shows a removable chip for the chosen focus' do
      visit activities_path(task_type: 'action', focus: [heating.id])

      expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')

      find('#activities-selected-filters .btn', text: 'Heating').click

      expect(page).to have_text('2 school actions found')
      expect(page).to have_no_checked_field('Heating')
      expect(page).to have_current_path(/task_type=action/)
    end

    it 'offers focus after switching task type from activities' do
      visit activities_path

      within('#activities-task-type-form') do
        find('label.forms-filter-button', text: 'School actions').click
        find('input[type=submit]').click
      end

      expect(page).to have_text('2 school actions found')
      expect(page).to have_text('I want to focus on…')
      expect(page).to have_no_checked_field('A topic')
    end
  end
end
