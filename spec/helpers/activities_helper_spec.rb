# frozen_string_literal: true

require 'rails_helper'

describe ActivitiesHelper do
  describe '#learning_stage_age_range' do
    it 'formats the stage age range' do
      stage = build(:learning_stage, lower_age: 5, upper_age: 7)

      expect(helper.learning_stage_age_range(stage)).to eq('Ages 5–7')
    end

    it 'is blank when the stage has no ages' do
      stage = build(:learning_stage, lower_age: nil, upper_age: nil)

      expect(helper.learning_stage_age_range(stage)).to eq('')
    end
  end

  describe '#selected_learning_stages_abbreviation_range' do
    it 'shows only the lowest and highest selected stages' do
      ks1 = build(:learning_stage, abbreviation: 'KS1', position: 1)
      ks2 = build(:learning_stage, abbreviation: 'KS2', position: 2)
      ks3 = build(:learning_stage, abbreviation: 'KS3', position: 3)

      expect(helper.selected_learning_stages_abbreviation_range([ks1, ks2, ks3])).to eq('KS1 - KS3')
    end

    it 'shows a single stage without a dash' do
      ks1 = build(:learning_stage, abbreviation: 'KS1', position: 1)

      expect(helper.selected_learning_stages_abbreviation_range([ks1])).to eq('KS1')
    end
  end

  describe '#selected_learning_stages_age_range' do
    it 'uses the lowest lower age and highest upper age' do
      ks1 = build(:learning_stage, lower_age: 5, upper_age: 7)
      ks3 = build(:learning_stage, lower_age: 11, upper_age: 14)

      expect(helper.selected_learning_stages_age_range([ks1, ks3])).to eq('Ages 5–14')
    end

    it 'handles a single stage' do
      ks1 = build(:learning_stage, lower_age: 5, upper_age: 7)

      expect(helper.selected_learning_stages_age_range([ks1])).to eq('Ages 5–7')
    end

    it 'is blank when no selected stage has ages' do
      stage = build(:learning_stage, lower_age: nil, upper_age: nil)

      expect(helper.selected_learning_stages_age_range([stage])).to eq('')
    end
  end
end
