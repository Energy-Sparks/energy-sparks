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
    let(:visit_path) { activities_path }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             learning_stages: [stage], durations: [duration])
      create(:intervention_type, name: 'Boiler upgrade', focuses: [focus_label])
      visit visit_path
    end

    context 'when a learning stage is selected' do
      let(:visit_path) { activities_path(learning_stages: [stage.id]) }

      it 'colours a checked stage checkbox yellow', :js do
        expect(background_colour("#activities-stage-#{stage.id}")).to eq('rgb(249, 178, 51)')
      end
    end

    context 'when a duration is selected' do
      let(:visit_path) { activities_path(duration: [duration.id]) }

      it 'colours a checked duration checkbox yellow', :js do
        expect(background_colour("#activities-duration-#{duration.id}")).to eq('rgb(249, 178, 51)')
      end
    end

    context 'when an action focus is selected' do
      let(:visit_path) { activities_path(task_type: 'action', focus: [focus_label.id]) }

      it 'colours a checked action focus checkbox blue', :js do
        expect(background_colour("#activities-focus-#{focus_label.id}")).to eq('rgb(60, 100, 195)')
      end
    end
  end
end
