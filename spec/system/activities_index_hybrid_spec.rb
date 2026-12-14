# frozen_string_literal: true

require 'rails_helper'

# The hybrid layout is the compact layout with the task type cards moved from
# the header into the white filter panel.
describe 'activities index hybrid layout' do
  def choose_hybrid_topics(*topics)
    find('a.nav-link', text: 'Topic').click unless page.has_css?('#activities-topics-collapse.show')
    within('#activities-topics-collapse') do
      topics.each { |topic| check "activities-hybrid-topic-#{topic.id}" }
      find('input[type=submit]').click
    end
  end

  def choose_hybrid_aims(*aims)
    find('a.nav-link', text: 'Aim').click unless page.has_css?('#activities-aims-collapse.show')
    within('#activities-aims-collapse') do
      aims.each { |aim| check "activities-hybrid-aim-#{aim.id}" }
      find('input[type=submit]').click
    end
  end

  def choose_hybrid_focuses(*focuses)
    within('#activities-focus-collapse') do
      focuses.each { |focus| check "activities-hybrid-focus-#{focus.id}" }
      find('input[type=submit]').click
    end
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let!(:other_topic) { create(:label, label_type: :topic, name: 'Transport') }
    let!(:aim) { create(:label, label_type: :aim, name: 'Reduce electricity baseload') }
    let!(:other_aim) { create(:label, label_type: :aim, name: 'Reduce gas') }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category, topics: [heating])
      create(:intervention_type, name: 'An action')
      Flipper.enable(:activities_version_switcher)
    end

    after { Flipper.disable(:activities_version_switcher) }

    it 'keeps the task type cards in the header with the compact filters below' do
      visit activities_path(layout: 'hybrid')

      expect(page).to have_css('.container-fluid.adult #activities-task-type-form')
      expect(page).to have_css('#activities-hybrid-panel #activities-compact-filters')
      expect(page).to have_css('.activities-results-band')
    end

    it 'puts the filters in a collapsible left navigation' do
      visit activities_path(layout: 'hybrid')

      %w[Duration Subject Topic Aim].each do |heading|
        expect(page).to have_css('#activities-hybrid-filters a.nav-link', text: heading)
      end

      expect(page).to have_css('#activities-duration-collapse.show')
      expect(page).to have_no_css('#activities-subject-collapse.show')
      expect(page).to have_no_css('#activities-topics-collapse.show')
      expect(page).to have_no_css('#activities-aims-collapse.show')
    end

    it 'shows a chip for the search term' do
      visit activities_path(layout: 'hybrid', search: 'Heating')

      expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
    end

    it 'lists the topics inside the collapsed topics section' do
      visit activities_path(layout: 'hybrid')

      expect(page).to have_css("#activities-hybrid-topic-#{heating.id}", visible: :all)
      expect(page).to have_css('#activities-topics-collapse', text: heating.name, visible: :all)
    end

    it 'is reachable from the layout switch' do
      visit activities_path

      click_on 'Hybrid'

      expect(page).to have_current_path(/layout=hybrid/)
      expect(page).to have_css('.container-fluid.adult #activities-task-type-form')
    end

    context 'when several sections have changes' do
      let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }
      let(:subject_area) { create(:subject_area, name: 'Science', country: :england) }

      before do
        ActivityType.find_by(name: 'Heating activity').update!(
          durations: [duration], subject_areas: [subject_area]
        )
      end

      it 'applies them all with one Apply button' do
        visit activities_path(layout: 'hybrid')
        within('#activities-duration-collapse') { check "activities-duration-#{duration.id}" }
        within('#activities-subject-collapse') { check "activities-subject-#{subject_area.id}" }
        within('#activities-duration-collapse') { find('input[type=submit]').click }

        expect(page).to have_css('#activities-selected-filters .btn', text: duration.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: subject_area.name)
      end
    end

    context 'with javascript', :js do
      it 'selects an aim from the aims section' do
        visit activities_path(layout: 'hybrid')

        choose_hybrid_aims(aim)

        expect(page).to have_current_path(/aim/)
        expect(page).to have_css('#activities-selected-filters .btn', text: aim.name)
        expect(page).to have_css('#activities-aims-collapse.show')
      end

      it 'opens focus by default on the action page' do
        focus = create(:label, label_type: :focus, name: 'Heating')
        create(:intervention_type, name: 'Insulate the loft', focuses: [focus])

        visit activities_path(layout: 'hybrid')
        find('a.nav-link', text: 'Duration').click
        expect(page).to have_no_css('#activities-duration-collapse.show')

        visit activities_path(layout: 'hybrid', task_type: 'action')

        expect(page).to have_css('#activities-focus-collapse.show')
        expect(page).to have_css("#activities-hybrid-focus-#{focus.id}")
      end

      it 'selects a topic and an aim at the same time' do
        visit activities_path(layout: 'hybrid')

        choose_hybrid_topics(heating)
        expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)

        choose_hybrid_aims(aim)

        expect(page).to have_current_path(/topic.*aim/)
        expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: aim.name)
      end

      it 'selects multiple topics' do
        create(:activity_type, name: 'Transport activity', activity_category: category,
                               topics: [other_topic])

        visit activities_path(layout: 'hybrid')

        choose_hybrid_topics(heating, other_topic)

        expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: other_topic.name)
        expect(page).to have_text('Heating activity')
        expect(page).to have_text('Transport activity')
      end

      it 'selects multiple aims' do
        ActivityType.find_by(name: 'Heating activity').update!(aims: [aim])
        create(:activity_type, name: 'Transport activity', activity_category: category,
                               aims: [other_aim])

        visit activities_path(layout: 'hybrid')

        choose_hybrid_aims(aim, other_aim)

        expect(page).to have_css('#activities-selected-filters .btn', text: aim.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: other_aim.name)
        expect(page).to have_text('Heating activity')
        expect(page).to have_text('Transport activity')
      end

      it 'starts from the default sections after a plain page load' do
        visit activities_path(layout: 'hybrid')
        find('a.nav-link', text: 'Subject').click
        expect(page).to have_css('#activities-subject-collapse.show')

        visit activities_path(layout: 'hybrid')

        expect(page).to have_css('#activities-duration-collapse.show')
        expect(page).to have_no_css('#activities-subject-collapse.show')
      end

      it 'selects multiple focuses' do
        heating = create(:label, label_type: :focus, name: 'Heating')
        lighting = create(:label, label_type: :focus, name: 'Lighting')
        create(:intervention_type, name: 'Boiler upgrade', focuses: [heating])
        create(:intervention_type, name: 'LED swap', focuses: [lighting])

        visit activities_path(layout: 'hybrid', task_type: 'action')
        choose_hybrid_focuses(heating, lighting)

        expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
        expect(page).to have_css('#activities-selected-filters .btn', text: 'Lighting')
        expect(page).to have_text('Boiler upgrade')
        expect(page).to have_text('LED swap')
      end

      it 'remembers which sections were open before the filter submitted' do
        duration = create(:label, label_type: :duration, name: 'Under 30 mins')

        visit activities_path(layout: 'hybrid')
        find('a.nav-link', text: 'Topic').click
        expect(page).to have_css('#activities-topics-collapse.show')

        within('#activities-duration-collapse') do
          check "activities-duration-#{duration.id}"
          find('input[type=submit]', visible: :all).click
        end

        expect(page).to have_css('#activities-topics-collapse.show')
        expect(page).to have_css("#activities-hybrid-topic-#{heating.id}", visible: :all)
      end
    end

    it 'switches task type from the hybrid panel' do
      visit activities_path(layout: 'hybrid')

      within('#activities-task-type-form') do
        find('label.forms-filter-button', text: 'School actions').click
        find('input[type=submit]').click
      end

      expect(page).to have_text('school action')
      expect(page).to have_current_path(/task_type=action/)
      expect(page).to have_no_current_path(/layout=/)
    end
  end
end
