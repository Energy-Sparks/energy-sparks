# frozen_string_literal: true

require 'rails_helper'

# The white layout is a copy of the full layout for now.
describe 'activities index white layout' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
      Flipper.enable(:activities_version_switcher)
    end

    after { Flipper.disable(:activities_version_switcher) }

    it 'renders the full view content' do
      visit activities_path(layout: 'white')

      expect(page).to have_current_path(/layout=white/)
      expect(page).to have_css('#activities-explore-filters')
      expect(page).to have_css('label.activities-tile', text: 'England')
      expect(page).to have_text('Heating activity')
    end

    it 'opens duration but leaves subject closed by default' do
      visit activities_path(layout: 'white')

      expect(page).to have_css('#activities-duration-collapse.show')
      expect(page).to have_no_css('#activities-subject-collapse.show')
    end

    it 'is reachable from the layout switch' do
      visit activities_path

      click_on 'White'

      expect(page).to have_current_path(/layout=white/)
      expect(page).to have_css('#activities-explore-filters')
    end
  end
end
