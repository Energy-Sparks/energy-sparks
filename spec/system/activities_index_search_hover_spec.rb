# frozen_string_literal: true

require 'rails_helper'

describe 'activities index search hover' do
  context 'with the activities index feature', with_feature: :activities_index do
    before do
      category = create(:activity_category)
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
    end

    it 'tints the activity search on hover', :js do
      visit activities_path
      find_by_id('activities-compact-search').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-compact-search')).backgroundColor"
             )).to eq('rgb(253, 239, 200)')
    end

    it 'tints the action search on hover', :js do
      visit activities_path(task_type: 'action')
      find_by_id('activities-compact-search').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-compact-search')).backgroundColor"
             )).to eq('rgb(220, 236, 253)')
    end
  end
end
