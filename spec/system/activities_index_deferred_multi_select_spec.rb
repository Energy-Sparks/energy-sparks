# frozen_string_literal: true

require 'rails_helper'

describe 'deferred multi-select in the full layout', :js do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:short) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:long) { create(:label, label_type: :duration, name: 'Over 1 hr') }
    let(:science) { create(:subject_area, name: 'Science', country: :england) }

    before do
      create(:activity_type, name: 'Short science', activity_category: category,
                             durations: [short], subject_areas: [science])
      create(:activity_type, name: 'Long only', activity_category: category, durations: [long])
      visit activities_path(layout: 'full')
    end

    it 'lets several durations be ticked before anything is applied' do
      page.execute_script('window.__notReloaded = true')
      sleep 0.1

      find('.form-check label', text: 'Under 30 mins').click
      find('.form-check label', text: 'Over 1 hr').click

      expect(page.evaluate_script('window.__notReloaded')).to be true
      expect(page).to have_checked_field('Under 30 mins')
      expect(page).to have_checked_field('Over 1 hr')
    end

    it 'reveals the apply button once something changes' do
      within('#activities-duration-form') do
        expect(page).to have_css('input[type=submit].btn-primary.w-100', visible: :all)
        expect(page).to have_button('Apply', visible: :hidden)

        find('.form-check label', text: 'Under 30 mins').click

        expect(page).to have_button('Apply', visible: :visible)
      end
    end

    it 'applies every selection when the button is used' do
      within('#activities-duration-form') do
        find('.form-check label', text: 'Under 30 mins').click
        find('.form-check label', text: 'Over 1 hr').click
        find('input[type=submit]').click
      end

      expect(page).to have_current_path(/duration/)
      expect(page).to have_text('Short science')
      expect(page).to have_text('Long only')
    end
  end
end
