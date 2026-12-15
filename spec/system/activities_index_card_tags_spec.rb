# frozen_string_literal: true

require 'rails_helper'

describe 'activities index card tags' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:subject_area) { create(:subject_area, name: 'Science', country: :england) }
    let(:stage) do
      create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: :england,
                              position: 1, lower_age: 5, upper_age: 7)
    end

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             subject_areas: [subject_area], learning_stages: [stage])
      create(:intervention_type, name: 'An action')
    end

    it 'does not show card tags' do
      visit activities_path

      expect(page).to have_css('#tasks .layout-cards-task')
      expect(page).to have_no_css('#tasks .task-card-tags')
    end
  end
end
