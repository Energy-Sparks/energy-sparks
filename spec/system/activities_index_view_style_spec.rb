# frozen_string_literal: true

require 'rails_helper'

describe 'activities index card view style' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }

    let(:toggle_metrics_script) do
      <<~JS
        (() => {
          const box = (el) => el.getBoundingClientRect();
          const sort = box(document.querySelector('.activities-sort-form'));
          const group = box(document.querySelector('.activities-view-switch'));
          const buttons = [...document.querySelectorAll('.activities-view-switch-link')].map(box);
          return {
            sort: [sort.height, Math.round(sort.top)],
            group: [group.height, Math.round(group.top)],
            sizes: buttons.map((r) => [Math.round(r.width * 100) / 100, Math.round(r.height * 100) / 100, Math.round(r.top)])
          };
        })()
      JS
    end

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category)
    end

    it 'hovers the unselected view in the activity colour', :js do
      visit activities_path(layout: 'hybrid')
      find('.activities-view-switch-link[title="List view"]').hover

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('.activities-view-switch-link[title=\"List view\"]'))" \
               '.backgroundColor'
             )).to eq('rgb(253, 239, 200)')
    end

    it 'starts in the grid view' do
      visit activities_path(layout: 'hybrid')

      expect(page).to have_css('#tasks:not(.task-list-view)')
      expect(page).to have_css('.activities-view-switch-link.current[title="Grid view"]')
    end

    it 'switches to the list view' do
      visit activities_path(layout: 'hybrid')

      find('.activities-view-switch-link[title="List view"]').click

      expect(page).to have_current_path(/view_style=list/)
      expect(page).to have_css('#tasks.task-list-view')
      expect(page).to have_css('.activities-view-switch-link.current[title="List view"]')
    end

    it 'switches back to the grid view' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      find('.activities-view-switch-link[title="Grid view"]').click

      expect(page).to have_css('#tasks:not(.task-list-view)')
    end

    it 'matches the sort control height with square buttons', :js do
      visit activities_path(layout: 'hybrid')

      metrics = page.evaluate_script(toggle_metrics_script)

      expect(metrics['group']).to eq(metrics['sort'])
      expect(metrics['sizes'].uniq.length).to eq(1)
      expect(metrics['sizes'].first.first).to eq(metrics['sizes'].first.second)
    end

    it 'uses white for the selected icon and muted blue for the others', :js do
      visit activities_path(layout: 'hybrid')

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('.activities-view-switch-link.current i')).color"
             )).to eq('rgb(255, 255, 255)')
      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('.activities-view-switch-link:not(.current) i')).color"
             )).to eq('rgba(51, 67, 117, 0.75)')
    end

    it 'renders the view icons at 14px', :js do
      visit activities_path(layout: 'hybrid')

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('.activities-view-switch-link i')).fontSize"
             )).to eq('14px')
    end

    it 'switches to the compact view' do
      visit activities_path(layout: 'hybrid')

      find('.activities-view-switch-link[title="Compact view"]').click

      expect(page).to have_current_path(/view_style=compact/)
      expect(page).to have_css('#tasks.task-compact-view')
      expect(page).to have_css('.activities-view-switch-link.current[title="Compact view"]')
    end

    it 'marks the compact view with the table-cells icon' do
      visit activities_path(layout: 'hybrid')

      expect(page).to have_css('.activities-view-switch-link[title="Compact view"] .fa-table-cells')
    end

    it 'lays the compact cards out with the image beside the title', :js do
      visit activities_path(layout: 'hybrid', view_style: 'compact')

      expect(page.evaluate_script(
               "getComputedStyle(document.querySelector('#tasks .layout-cards-task')).display"
             )).to eq('grid')
    end

    it 'keeps the list view when a filter is applied' do
      duration = create(:label, label_type: :duration, name: 'Under 30 mins')
      ActivityType.find_by(name: 'Heating activity').update!(durations: [duration])

      visit activities_path(layout: 'hybrid', view_style: 'list')

      within('#activities-duration-collapse') do
        check "activities-duration-#{duration.id}"
        find('input[type=submit]').click
      end

      expect(page).to have_current_path(/view_style=list/)
      expect(page).to have_css('#tasks.task-list-view')
    end
  end
end
