# frozen_string_literal: true

require 'rails_helper'

describe 'activities index search hover' do
  context 'with the activities index feature', with_feature: :activities_index do
    before do
      category = create(:activity_category)
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
    end

    it 'tints the compact activity search on hover', :js do
      visit activities_path(layout: 'compact')
      find_by_id('activities-compact-search').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-compact-search')).backgroundColor"
             )).to eq('rgb(253, 239, 200)')
    end

    it 'tints the compact action search on hover', :js do
      visit activities_path(layout: 'compact', task_type: 'action')
      find_by_id('activities-compact-search').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-compact-search')).backgroundColor"
             )).to eq('rgb(220, 236, 253)')
    end

    it 'tints the full activity search on hover', :js do
      visit activities_path(layout: 'full')
      find_by_id('activities-full-search').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-full-search')).backgroundColor"
             )).to eq('rgb(253, 239, 200)')
    end
  end
end
