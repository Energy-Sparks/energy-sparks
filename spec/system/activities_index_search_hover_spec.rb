# frozen_string_literal: true

require 'rails_helper'

describe 'activities index search hover' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:visit_path) { activities_path }

    before do
      category = create(:activity_category)
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
      visit visit_path
    end

    it 'tints the activity search on hover', :js do
      find_by_id('activities-search').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-search')).backgroundColor"
             )).to eq('rgb(253, 239, 200)')
    end

    context 'when viewing actions' do
      let(:visit_path) { activities_path(task_type: 'action') }

      it 'tints the action search on hover', :js do
        find_by_id('activities-search').hover

        expect(page.evaluate_script(
                 "getComputedStyle(document.querySelector('#activities-search')).backgroundColor"
               )).to eq('rgb(220, 236, 253)')
      end
    end
  end
end
