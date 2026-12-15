# frozen_string_literal: true

require 'rails_helper'

describe 'activities index filter checkbox colours' do
  def background_colour(selector)
    page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).backgroundColor")
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:stage) do
      create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: :england,
                              position: 1, lower_age: 5, upper_age: 7)
    end
    let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:focus_label) { create(:label, label_type: :focus, name: 'Heating') }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             learning_stages: [stage], durations: [duration])
      create(:intervention_type, name: 'Boiler upgrade', focuses: [focus_label])
    end

    it 'colours a checked stage checkbox yellow', :js do
      visit activities_path(learning_stages: [stage.id])

      expect(background_colour("#activities-compact-stage-#{stage.id}")).to eq('rgb(249, 178, 51)')
    end

    it 'colours a checked duration checkbox yellow', :js do
      visit activities_path(duration: [duration.id])

      expect(background_colour("#activities-duration-#{duration.id}")).to eq('rgb(249, 178, 51)')
    end

    it 'colours a checked action focus checkbox blue', :js do
      visit activities_path(task_type: 'action', focus: [focus_label.id])

      expect(background_colour("#activities-hybrid-focus-#{focus_label.id}")).to eq('rgb(60, 100, 195)')
    end
  end
end
