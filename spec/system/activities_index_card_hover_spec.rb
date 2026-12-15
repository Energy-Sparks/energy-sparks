# frozen_string_literal: true

require 'rails_helper'

describe 'activities index card hover' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
    end

    it 'adds a shadow to activity cards without changing the outline', :js do
      visit activities_path

      find('#tasks .layout-cards-task.task-activity').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#tasks .task-activity .card-body'))" \
               '.borderRightColor'
             )).to eq('rgb(220, 220, 220)')
      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#tasks .task-activity')).boxShadow"
             )).not_to eq('none')
    end

    it 'adds a shadow to action cards without changing the outline', :js do
      visit activities_path(task_type: 'action')

      find('#tasks .layout-cards-task.task-action').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#tasks .task-action .card-body'))" \
               '.borderRightColor'
             )).to eq('rgb(220, 220, 220)')
      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#tasks .task-action')).boxShadow"
             )).not_to eq('none')
    end
  end
end
