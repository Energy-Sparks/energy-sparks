# frozen_string_literal: true

require 'rails_helper'

describe 'activities index compact layout' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let(:transport) { create(:label, label_type: :topic, name: 'Transport') }
    let!(:reduce_aim) { create(:label, label_type: :aim, name: 'Reduce electricity baseload') }
    let(:welsh_stage) { create(:learning_stage, name: 'Progression Step 1', abbreviation: 'PS1', country: :wales) }
    let(:england_stage) { create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england) }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category, topics: [heating],
                             learning_stages: [england_stage])
      create(:activity_type, name: 'Transport activity', activity_category: category, topics: [transport],
                             learning_stages: [england_stage])
    end

    it 'shows the compact filter band and no sidebar' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#activities-compact-filters')
      expect(page).to have_no_css('#activities-explore-filters')
    end

    # The filter controls do nothing without these modules, and a missing module
    # tag is invisible on the page, so assert it is actually emitted.
    it 'loads the filter scripts in the head' do
      [activities_path, activities_path(layout: 'compact')].each do |path|
        visit path

        expect(page).to have_css('script[type="module"]',
                                 text: %r{activities/filter_form}, visible: :all)
      end
    end

    context 'when there is more than one page of results' do
      before { 3.times { create_list(:activity_type, 9, activity_category: category) } }

      it 'centres the pagination under the results' do
        visit activities_path(layout: 'compact')

        expect(page).to have_css('.activities-pagination.d-flex.justify-content-center')
      end
    end

    it 'keeps the full layout available and unchanged' do
      visit activities_path(layout: 'full')

      expect(page).to have_css('#activities-explore-filters')
      expect(page).to have_no_css('#activities-compact-filters')
    end

    # Actions have no country or curriculum classifications, so the country
    # filter should not be offered for them in either layout.
    it 'does not offer a country filter for school actions' do
      [activities_path, activities_path(layout: 'compact')].each do |path|
        visit "#{path}#{path.include?('?') ? '&' : '?'}task_type=action"

        # Assert something positive first, then the absence
        expect(page).to have_text('school actions found')
        expect(page).to have_no_field('country', visible: :visible)
        expect(page).to have_no_text(I18n.t('activities.index.country.title'))
      end
    end

    it 'still offers the country filter for activities' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#activities-compact-country')
    end

    it 'filters by country from the compact bar' do
      visit activities_path(layout: 'compact')
      within('#activities-compact-country-form') do
        choose 'activities-compact-country-wales'
        find('input[type=submit]', visible: :all).click
      end

      expect(page).to have_current_path(/layout=compact/)
      expect(page).to have_current_path(/country=wales/)
    end

    it 'filters by task type from the compact bar' do
      visit activities_path(layout: 'compact')

      within('#activities-task-type-form') do
        find('label.forms-filter-button', text: 'School actions').click
        find('input[type=submit]').click
      end

      expect(page).to have_text('school actions found')
      expect(page).to have_current_path(/task_type=action/)
    end

    it 'labels the stage filter as what the school is looking for' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#activities-compact-stages-label',
                               text: 'Suitable for…')
    end

    it 'labels the compact country and stage controls like the full view' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#activities-compact-country-label', text: 'Our school is in...')
      expect(page).to have_css('#activities-compact-stages-label',
                               text: 'Suitable for…')
    end

    it 'filters by learning stage from the compact dropdown' do
      visit activities_path(layout: 'compact')

      within('#activities-compact-stages-form') do
        check "activities-compact-stage-#{england_stage.id}"
        find('input[type=submit]', visible: :all).click
      end

      expect(page).to have_current_path(/learning_stages/)
      expect(page).to have_text('Heating activity')
    end

    it 'offers separate topic and aim dropdowns' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#activities-compact-topic', text: 'Topic')
      expect(page).to have_css('#activities-compact-aim', text: 'Aim')
    end

    it 'filters by topic from the compact band' do
      visit activities_path(layout: 'compact')

      within('#activities-compact-topic-form') do
        choose "activities-compact-topic-#{heating.id}"
        find('input[type=submit]', visible: :all).click
      end

      expect(page).to have_text('Heating activity')
      expect(page).to have_no_text('Transport activity')
      expect(page).to have_current_path(/layout=compact/)
    end

    context 'when an aim is chosen after a topic' do
      before do
        visit activities_path(layout: 'compact')

        within('#activities-compact-topic-form') do
          choose "activities-compact-topic-#{heating.id}"
          find('input[type=submit]', visible: :all).click
        end

        within('#activities-compact-aim-form') do
          choose "activities-compact-aim-#{reduce_aim.id}"
          find('input[type=submit]', visible: :all).click
        end
      end

      it 'keeps only the aim' do
        expect(page).to have_css('#activities-compact-topic', text: 'Topic')
        expect(page).to have_css('#activities-compact-aim', text: reduce_aim.name)
        expect(page).to have_no_css('#activities-selected-filters .btn', text: heating.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: reduce_aim.name)
      end
    end

    context 'when a topic is chosen after an aim' do
      before do
        visit activities_path(layout: 'compact')

        within('#activities-compact-aim-form') do
          choose "activities-compact-aim-#{reduce_aim.id}"
          find('input[type=submit]', visible: :all).click
        end

        within('#activities-compact-topic-form') do
          choose "activities-compact-topic-#{heating.id}"
          find('input[type=submit]', visible: :all).click
        end
      end

      it 'keeps only the topic' do
        expect(page).to have_css('#activities-compact-aim', text: 'Aim')
        expect(page).to have_css('#activities-compact-topic', text: heating.name)
        expect(page).to have_no_css('#activities-selected-filters .btn', text: reduce_aim.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)
      end
    end

    it 'filters by search text' do
      visit activities_path(layout: 'compact')

      within('#activities-compact-search-form') do
        fill_in 'activities-compact-search', with: 'Heating'
        find('input[type=submit]', visible: :all).click
      end

      expect(page).to have_current_path(/search=Heating/)
      expect(page).to have_text('Heating activity')
      expect(page).to have_no_text('Transport activity')
    end

    it 'paginates only in the compact layout' do
      visit activities_path(layout: 'compact')

      expect(page).to have_css('#tasks .card', count: 2)
    end

    it 'carries the layout through the task type switch' do
      visit activities_path(layout: 'compact')

      within('#activities-task-type-form') do
        find('label.forms-filter-button', text: 'School actions').click
        find('input[type=submit]').click
      end

      expect(page).to have_css('#activities-compact-filters')
    end
  end
end
