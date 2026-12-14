# frozen_string_literal: true

require 'rails_helper'

describe 'selected filter chips' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let(:stage) do
      create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england,
                              position: 2, lower_age: 7, upper_age: 11)
    end

    before do
      create(:activity_type, name: 'An activity', activity_category: category,
                             topics: [heating], learning_stages: [stage])
    end

    it 'lists no chips when only task type and country are set' do
      visit activities_path

      expect(page).to have_css('#activities-results-count')
      expect(page).to have_no_css('#activities-selected-filters .btn')
    end

    it 'lists only the filters the user chose' do
      visit activities_path(topic: [heating.id])

      expect(page.all('#activities-selected-filters .btn').map { |chip| chip.text.strip }).to eq(['Heating'])
    end

    it 'shows the age range and stage name in the learning stage chip' do
      visit activities_path(learning_stages: [stage.id])

      expect(page).to have_css('#activities-selected-filters .btn', text: 'Ages 7–11 · Key Stage 2')
    end

    it 'shows the search term as a removable chip' do
      visit activities_path(search: 'Heating')

      expect(page.all('#activities-selected-filters .btn').map { |chip| chip.text.strip }).to eq(['Heating'])

      find('#activities-selected-filters .btn', text: 'Heating').click

      expect(page).to have_no_css('#activities-selected-filters .btn')
      expect(page).to have_no_link('Clear all')
    end

    it 'clears the search term with clear all' do
      visit activities_path(search: 'Heating')

      click_link 'Clear all'

      expect(page).to have_no_css('#activities-selected-filters .btn')
      expect(page).to have_no_link('Clear all')
    end

    it 'does not repeat the task type or country' do
      visit activities_path(topic: [heating.id])

      expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
      expect(page).to have_no_css('#activities-selected-filters .btn', text: 'Educational activities')
      expect(page).to have_no_css('#activities-selected-filters .btn', text: 'England')
    end
  end
end
