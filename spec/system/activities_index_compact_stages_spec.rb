# frozen_string_literal: true

require 'rails_helper'

# The compact learning stages menu stays open while several stages are ticked,
# and applies them together with its own Apply button.
describe 'compact learning stages multi-select', :js do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:stage_one) do
      create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: :england, position: 1)
    end
    let(:stage_two) do
      create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england, position: 2)
    end

    before do
      create(:activity_type, name: 'KS1 activity', activity_category: category,
                             learning_stages: [stage_one])
      create(:activity_type, name: 'KS2 activity', activity_category: category,
                             learning_stages: [stage_two])
      visit activities_path(layout: 'compact')
      find_by_id('activities-compact-stages').click
    end

    it 'lets several stages be picked before applying' do
      page.execute_script('window.__notReloaded = true')

      within('#activities-compact-stages-form') do
        check "activities-compact-stage-#{stage_one.id}"
        check "activities-compact-stage-#{stage_two.id}"

        expect(page).to have_css('.dropdown-menu.show')
        expect(page).to have_button('Apply', visible: :visible)
      end

      expect(page.evaluate_script('window.__notReloaded')).to be true
    end

    it 'applies both stages when the menu Apply is used' do
      within('#activities-compact-stages-form') do
        check "activities-compact-stage-#{stage_one.id}"
        check "activities-compact-stage-#{stage_two.id}"
        find('input[type=submit]').click
      end

      expect(page).to have_current_path(/learning_stages/)
      expect(page).to have_text('KS1 activity')
      expect(page).to have_text('KS2 activity')
    end
  end
end
