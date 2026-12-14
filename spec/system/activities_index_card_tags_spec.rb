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

    it 'hides card tags on the hybrid view' do
      visit activities_path(layout: 'hybrid')

      expect(page).to have_css('#tasks.activities-tags-hidden')
    end

    it 'shows card tags on the other layouts' do
      %w[full compact white].each do |layout|
        visit activities_path(layout:)

        expect(page).to have_css('#tasks .task-card-tags', text: 'Science')
        expect(page).to have_no_css('#tasks.activities-tags-hidden')
      end
    end
  end
end
