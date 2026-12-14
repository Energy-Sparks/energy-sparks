# frozen_string_literal: true

require 'rails_helper'

describe 'deferred filters in the offcanvas', :js do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let(:transport) { create(:label, label_type: :topic, name: 'Transport') }
    let(:short) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:long) { create(:label, label_type: :duration, name: 'Over 1 hr') }
    let(:science) { create(:subject_area, name: 'Science', country: :england) }
    let(:geography) { create(:subject_area, name: 'Geography', country: :england) }

    # The inputs are visually hidden, so the label is the click target
    let(:click_option) do
      ->(text) { find('.form-check label', text: text).click }
    end

    before do
      create(:activity_type, name: 'Heating short science', activity_category: category,
                             topics: [heating], durations: [short], subject_areas: [science])
      create(:activity_type, name: 'Transport long geography', activity_category: category,
                             topics: [transport], durations: [long], subject_areas: [geography])
      visit activities_path(layout: 'compact')
      find('button[data-bs-target="#activities-more-filters"]').click
      sleep 0.4
    end

    it 'does not reload when changing several filters in the panel' do
      page.execute_script('window.__notReloaded = true')

      within('#activities-more-filters-form') do
        click_option.call('Under 30 mins')
        click_option.call('Science')
      end

      # Still on the same page: no reload, panel still open
      expect(page.evaluate_script('window.__notReloaded')).to be true
      expect(page).to have_css('#activities-more-filters.show')
      expect(page).to have_current_path(%r{/activities\?})
    end

    it 'applies all of them when the panel closes' do
      within('#activities-more-filters-form') do
        click_option.call('Under 30 mins')
        click_option.call('Science')
      end

      find('.offcanvas-header .btn-close').click

      expect(page).to have_text('Heating short science')
      expect(page).to have_no_text('Transport long geography')
      expect(page).to have_current_path(/duration/)
      expect(page).to have_current_path(/subject/)
    end

    it 'does not reload when the panel closes without any changes' do
      find('.offcanvas-header .btn-close').click
      sleep 0.3

      expect(page).to have_css('#activities-more-filters', visible: :all)
      expect(page).to have_current_path(%r{/activities\?layout=compact})
    end
  end
end
