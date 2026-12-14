# frozen_string_literal: true

require 'rails_helper'

# The views are the same page with a different layout, so the switch is a set
# of links that keeps every other filter in the URL.
describe 'activities index layout switch' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category, topics: [heating])
      Flipper.enable(:activities_version_switcher)
    end

    after { Flipper.disable(:activities_version_switcher) }

    it 'defaults to the hybrid layout' do
      visit activities_path

      expect(page).to have_css('#activities-hybrid-filters')
      expect(page).to have_no_css('#activities-explore-filters')
      expect(page).to have_css('.activities-layout-switch [aria-current="page"]', text: 'Hybrid')
    end

    it 'switches from the default view to the compact view' do
      visit activities_path

      click_on 'Compact'

      expect(page).to have_current_path(/layout=compact/)
      expect(page).to have_css('#activities-compact-filters')
      expect(page).to have_no_css('#activities-explore-filters')
    end

    it 'switches from the compact view back to the full view' do
      visit activities_path(layout: 'compact')

      click_on 'Full'

      expect(page).to have_current_path(/layout=full/)
      expect(page).to have_css('#activities-explore-filters')
      expect(page).to have_no_css('#activities-compact-filters')
    end

    it 'clears the chosen filters when switching view' do
      visit activities_path(topic: [heating.id])

      click_on 'Compact'

      expect(page).to have_current_path(/layout=compact/)
      expect(page).to have_no_css('#activities-selected-filters .btn')
    end

    it 'clears the chosen filters when switching back' do
      visit activities_path(layout: 'compact', topic: [heating.id])

      click_on 'Full'

      expect(page).to have_css('#activities-explore-filters')
      expect(page).to have_no_checked_field('Heating')
    end

    it 'marks the view that is being shown' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('.activities-layout-switch [aria-current="page"]', text: 'Compact')
      expect(page).to have_css('.activities-layout-switch .fw-semibold.text-blue-very-dark',
                               text: 'Compact')
    end
  end
end
