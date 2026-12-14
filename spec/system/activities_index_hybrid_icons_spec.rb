# frozen_string_literal: true

require 'rails_helper'

describe 'activities index hybrid section icons' do
  def icon_colour_for(collapse_id)
    selector = "#activities-hybrid-filters a[href='##{collapse_id}'] i.fuel"
    page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).color")
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
    end

    it 'colours the activity section icons dark yellow', :js do
      visit activities_path(layout: 'hybrid')

      expect(icon_colour_for('activities-duration-collapse')).to eq('rgb(249, 178, 51)')
    end

    it 'colours the action section icons dark blue', :js do
      visit activities_path(layout: 'hybrid', task_type: 'action')

      expect(icon_colour_for('activities-focus-collapse')).to eq('rgb(60, 100, 195)')
    end

    it 'colours checked activity filters dark yellow', :js do
      duration = create(:label, label_type: :duration, name: 'Under 30 mins')
      ActivityType.find_by(name: 'Heating activity').update!(durations: [duration])

      visit activities_path(layout: 'hybrid', duration: [duration.id])

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-duration-#{duration.id}'))" \
               '.backgroundColor'
             )).to eq('rgb(249, 178, 51)')
    end

    it 'colours checked action filters dark blue', :js do
      focus = create(:label, label_type: :focus, name: 'Heating')
      create(:intervention_type, name: 'Boiler upgrade', focuses: [focus])

      visit activities_path(layout: 'hybrid', task_type: 'action', focus: [focus.id])

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#activities-hybrid-focus-#{focus.id}'))" \
               '.backgroundColor'
             )).to eq('rgb(60, 100, 195)')
    end
  end
end
