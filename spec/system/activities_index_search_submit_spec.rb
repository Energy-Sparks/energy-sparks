# frozen_string_literal: true

require 'rails_helper'

describe 'activities index search submit' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:activity_type, name: 'Transport activity', activity_category: category)
    end

    it 'shows the activity search title, placeholder and button' do
      visit activities_path

      expect(page).to have_css("label[for='activities-search']", text: 'Search activities')
      expect(page).to have_field(
        'activities-search',
        placeholder: 'Try ‘solar panels’, ‘electricity’ or ‘climate change’'
      )
      expect(page).to have_button('Search')
    end

    it 'shows the action search title, placeholder and button' do
      visit activities_path(task_type: 'action')

      expect(page).to have_css("label[for='activities-search']", text: 'Search actions')
      expect(page).to have_field(
        'activities-search',
        placeholder: 'Try ‘heating’, ‘lighting’ or ‘insulation’'
      )
      expect(page).to have_button('Search')
    end

    it 'submits the search with the button' do
      visit activities_path
      fill_in 'activities-search', with: 'Heating'
      find('.activities-search-submit').click

      expect(page).to have_current_path(/search=Heating/)
      expect(page).to have_text('Heating activity')
      expect(page).to have_no_text('Transport activity')
    end
  end
end
