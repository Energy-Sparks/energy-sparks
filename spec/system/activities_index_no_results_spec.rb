# frozen_string_literal: true

require 'rails_helper'

describe 'activities index empty state' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
    end

    it 'shows the activities message when nothing matches' do
      visit activities_path(search: 'zzzz-no-match')

      expect(page).to have_text('No matching activities. Try changing your filters or search terms.')
    end

    it 'shows the actions message when nothing matches' do
      visit activities_path(task_type: 'action', search: 'zzzz-no-match')

      expect(page).to have_text('No matching actions. Try changing your filters or search terms.')
    end

    it 'shows the message in the compact and hybrid layouts' do
      %w[compact hybrid].each do |layout|
        visit activities_path(layout:, search: 'zzzz-no-match')

        expect(page).to have_text('No matching activities. Try changing your filters or search terms.')
      end
    end
  end
end
