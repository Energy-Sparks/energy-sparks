# frozen_string_literal: true

require 'rails_helper'

describe 'activities index hybrid filter hover' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    it 'tints an unselected activity option yellow on hover', :js do
      duration = create(:label, label_type: :duration, name: 'Under 30 mins')
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             durations: [duration])

      visit activities_path(layout: 'hybrid')
      find('#activities-duration-collapse .activities-hybrid-option', text: duration.name).hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-duration-collapse " \
               ".activities-hybrid-option')).backgroundColor"
             )).to eq('rgb(253, 239, 200)')
    end

    it 'keeps a selected option grey on hover', :js do
      duration = create(:label, label_type: :duration, name: 'Under 30 mins')
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             durations: [duration])

      visit activities_path(layout: 'hybrid', duration: [duration.id])
      find('#activities-duration-collapse .activities-hybrid-option', text: duration.name).hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-duration-collapse " \
               ".activities-hybrid-option')).backgroundColor"
             )).to eq('rgb(246, 246, 246)')
    end

    it 'tints an unselected action option blue on hover', :js do
      focus = create(:label, label_type: :focus, name: 'Heating')
      create(:intervention_type, name: 'Boiler upgrade', focuses: [focus])

      visit activities_path(layout: 'hybrid', task_type: 'action')
      find('#activities-focus-collapse .activities-hybrid-option', text: focus.name).hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-focus-collapse " \
               ".activities-hybrid-option')).backgroundColor"
             )).to eq('rgb(220, 236, 253)')
    end
  end
end
