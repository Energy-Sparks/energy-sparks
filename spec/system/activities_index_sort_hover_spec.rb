# frozen_string_literal: true

require 'rails_helper'

describe 'activities index sort hover' do
  def sort_background
    page.evaluate_script(
      "getComputedStyle(document.querySelector('.activities-sort-form')).backgroundColor"
    )
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:visit_path) { activities_path }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
      visit visit_path
    end

    it 'tints the activity sort control yellow on hover', :js do
      find('.activities-sort-form').hover

      expect(sort_background).to eq('rgb(253, 239, 200)')
    end

    context 'when viewing actions' do
      let(:visit_path) { activities_path(task_type: 'action') }

      it 'tints the action sort control blue on hover', :js do
        find('.activities-sort-form').hover

        expect(sort_background).to eq('rgb(220, 236, 253)')
      end
    end
  end
end
