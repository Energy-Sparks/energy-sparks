# frozen_string_literal: true

require 'rails_helper'

describe 'activities version switcher' do
  context 'with the activities index feature', with_feature: :activities_index do
    it 'hides the layout switch by default' do
      visit activities_path

      expect(page).to have_css('#activities-hybrid-filters')
      expect(page).to have_no_css('.activities-layout-switch')
    end

    context 'when the version switcher flag is enabled' do
      before { Flipper.enable(:activities_version_switcher) }
      after { Flipper.disable(:activities_version_switcher) }

      it 'shows the layout switch' do
        visit activities_path

        expect(page).to have_css('.activities-layout-switch')
        expect(page).to have_link('Hybrid', href: /layout=hybrid/)
      end
    end
  end
end
