# frozen_string_literal: true

require 'rails_helper'

describe 'activities index stage ages' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let!(:key_stage_one) do
      create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: :england,
                              position: 1, lower_age: 5, upper_age: 7)
    end
    let!(:key_stage_two) do
      create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england,
                              position: 2, lower_age: 7, upper_age: 11)
    end
    let!(:key_stage_three) do
      create(:learning_stage, name: 'Key Stage 3', abbreviation: 'KS3', country: :england,
                              position: 3, lower_age: 11, upper_age: 14)
    end

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             learning_stages: [key_stage_one, key_stage_three])
    end

    it 'defaults the compact stage button to any age' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#activities-compact-stages', text: 'Any age')
    end

    it 'shows the combined age range and stage abbreviations for the selected stages' do
      visit activities_path(layout: 'compact', learning_stages: [key_stage_one.id, key_stage_three.id])

      expect(page).to have_css('#activities-compact-stages', text: 'Ages 5–14')
      expect(page).to have_css('#activities-compact-stages .f9', text: 'KS1 - KS3')
    end

    it 'shows only the lowest and highest selected stages' do
      visit activities_path(layout: 'compact',
                            learning_stages: [key_stage_one.id, key_stage_two.id, key_stage_three.id])

      expect(page).to have_css('#activities-compact-stages .f9', text: 'KS1 - KS3')
      expect(page).to have_no_css('#activities-compact-stages .f9', text: 'KS2')
    end

    it 'shows a single selected stage as its own range' do
      visit activities_path(layout: 'compact', learning_stages: [key_stage_one.id])

      expect(page).to have_css('#activities-compact-stages', text: 'Ages 5–7')
      expect(page).to have_css('#activities-compact-stages .f9', text: 'KS1')
    end

    it 'shows the age range before the stage name in the menu' do
      visit activities_path(layout: 'compact')
      find_by_id('activities-compact-stages').click

      expect(page).to have_css("label[for='activities-compact-stage-#{key_stage_one.id}']",
                               text: 'Ages 5–7 · Key Stage 1')
      expect(page).to have_css("label[for='activities-compact-stage-#{key_stage_three.id}']",
                               text: 'Ages 11–14 · Key Stage 3')
    end
  end
end
