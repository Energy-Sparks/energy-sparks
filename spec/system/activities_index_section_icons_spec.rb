# frozen_string_literal: true

require 'rails_helper'

describe 'activities index section icons' do
  def icon_colour_for(collapse_id)
    selector = "#activities-filter-nav a[href='##{collapse_id}'] i.fuel"
    page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).color")
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:focus_label) { create(:label, label_type: :focus, name: 'Heating') }
    let(:visit_path) { activities_path }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             durations: [duration])
      create(:intervention_type, name: 'Boiler upgrade', focuses: [focus_label])
      visit visit_path
    end

    it 'colours the activity section icons dark yellow', :js do
      expect(icon_colour_for('activities-duration-collapse')).to eq('rgb(249, 178, 51)')
    end

    context 'when viewing actions' do
      let(:visit_path) { activities_path(task_type: 'action') }

      it 'colours the action section icons dark blue', :js do
        expect(icon_colour_for('activities-focus-collapse')).to eq('rgb(60, 100, 195)')
      end
    end

    context 'when a duration is selected' do
      let(:visit_path) { activities_path(duration: [duration.id]) }

      it 'colours checked activity filters dark yellow', :js do
        expect(page.evaluate_script(
                 "getComputedStyle(document.querySelector('#activities-duration-#{duration.id}'))" \
                 '.backgroundColor'
               )).to eq('rgb(249, 178, 51)')
      end
    end

    context 'when an action focus is selected' do
      let(:visit_path) { activities_path(task_type: 'action', focus: [focus_label.id]) }

      it 'colours checked action filters dark blue', :js do
        expect(page.evaluate_script(
                 "getComputedStyle(document.querySelector('#activities-focus-#{focus_label.id}'))" \
                 '.backgroundColor'
               )).to eq('rgb(60, 100, 195)')
      end
    end
  end
end
