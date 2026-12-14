# frozen_string_literal: true

require 'rails_helper'

describe 'activities index view by toggle' do
  context 'with the activities index feature', :js, with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let(:aim) { create(:label, label_type: :aim, name: 'Reduce electricity baseload') }

    # The input is visually hidden, so the label is the click target
    let(:click_on_visible_label) do
      ->(text) { find('label[for^="activities-view-by-"]', text:).click }
    end

    before do
      create(:activity_type, name: 'Heated activity', activity_category: category,
                             topics: [heating], aims: [aim])
      visit activities_path(layout: 'full')
    end

    it 'switches to the aim list without reloading the page' do
      # A marker on the existing document; it survives an in-place swap only
      page.execute_script('window.__notReloaded = true')

      click_on_visible_label.call('Aim')

      expect(page).to have_css('.form-check', text: aim.name)
      expect(page).to have_no_css('.form-check', text: 'Heating')
      expect(page.evaluate_script('window.__notReloaded')).to be true
      expect(page).to have_current_path(/view_by=aim/)
    end

    it 'does not reload when switching back to topics' do
      click_on_visible_label.call('Aim')
      page.execute_script('window.__notReloaded = true')

      click_on_visible_label.call('Topic')

      expect(page).to have_css('.form-check', text: 'Heating')
      expect(page.evaluate_script('window.__notReloaded')).to be true
    end

    it 'marks the chosen list as checked' do
      click_on_visible_label.call('Aim')

      expect(page).to have_checked_field('Aim')
      expect(page).to have_no_checked_field('Topic')
    end

    it 'moves the selected button styling to the chosen list' do
      click_on_visible_label.call('Aim')

      expect(page).to have_css('label[for="activities-view-by-aim"].btn-primary')
      expect(page).to have_css('label[for="activities-view-by-topic"].btn-secondary')
      expect(page).to have_css('label[for="activities-view-by-aim"] .text-white')
    end

    it 'restores the topic list when going back' do
      click_on_visible_label.call('Aim')
      expect(page).to have_css('.form-check', text: aim.name)

      page.go_back

      expect(page).to have_css('.form-check', text: 'Heating')
      expect(page).to have_checked_field('Topic')
    end

    it 'hides the apply fallback button when javascript runs' do
      within('#activities-label-form') do
        expect(page).to have_button('Apply', class: 'activities-filter-submit', visible: :hidden)
      end
    end
  end

  context 'without javascript', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:aim) { create(:label, label_type: :aim, name: 'Reduce electricity baseload') }
    let(:topic) { create(:label, label_type: :topic, name: 'Heating') }

    before do
      create(:activity_type, name: 'An activity', activity_category: category, topics: [topic], aims: [aim])
    end

    it 'still switches list using the apply button' do
      visit activities_path(layout: 'full')
      within('#activities-view-by-form') do
        find('label[for="activities-view-by-aim"]').click
        find('input[type=submit]').click
      end

      expect(page).to have_css('.form-check', text: aim.name)
    end

    it 'applies a topic using the apply button' do
      visit activities_path(layout: 'full')
      find('.form-check label', text: 'Heating').click
      within('#activities-label-form') { find('input[type=submit]').click }

      expect(page).to have_checked_field('Heating')
    end
  end
end
