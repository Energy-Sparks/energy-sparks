# frozen_string_literal: true

require 'rails_helper'

describe 'activities index filter option hover' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:focus_label) { create(:label, label_type: :focus, name: 'Heating') }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             durations: [duration])
      create(:intervention_type, name: 'Boiler upgrade', focuses: [focus_label])
    end

    it 'tints an unselected activity option yellow on hover', :js do
      visit activities_path
      find('#activities-duration-collapse .activities-filter-option', text: duration.name).hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-duration-collapse " \
               ".activities-filter-option')).backgroundColor"
             )).to eq('rgb(253, 239, 200)')
    end

    it 'keeps a selected option grey on hover', :js do
      visit activities_path(duration: [duration.id])
      find('#activities-duration-collapse .activities-filter-option', text: duration.name).hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-duration-collapse " \
               ".activities-filter-option')).backgroundColor"
             )).to eq('rgb(246, 246, 246)')
    end

    it 'tints an unselected action option blue on hover', :js do
      visit activities_path(task_type: 'action')
      find('#activities-focus-collapse .activities-filter-option', text: focus_label.name).hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-focus-collapse " \
               ".activities-filter-option')).backgroundColor"
             )).to eq('rgb(220, 236, 253)')
    end
  end
end
