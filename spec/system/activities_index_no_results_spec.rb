# frozen_string_literal: true

require 'rails_helper'

describe 'activities index empty state' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:visit_path) { activities_path(search: 'zzzz-no-match') }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      create(:intervention_type, name: 'An action')
      visit visit_path
    end

    it 'shows the activities message when nothing matches' do
      expect(page).to have_text('No matching activities. Try changing your filters or search terms.')
    end

    context 'when viewing actions' do
      let(:visit_path) { activities_path(task_type: 'action', search: 'zzzz-no-match') }

      it 'shows the actions message when nothing matches' do
        expect(page).to have_text('No matching actions. Try changing your filters or search terms.')
      end
    end
  end
end
