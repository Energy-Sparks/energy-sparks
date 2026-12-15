# frozen_string_literal: true

require 'rails_helper'

# The task type cards sit in the header above the filter bar, with the
# collapsible filter navigation beside the results.
describe 'activities index page' do
  def choose_topics(*topics)
    find('a.nav-link', text: 'Topic').click unless page.has_css?('#activities-topics-collapse.show')
    within('#activities-topics-collapse') do
      topics.each { |topic| check "activities-topic-#{topic.id}" }
      find('input[type=submit]').click
    end
  end

  def choose_aims(*aims)
    find('a.nav-link', text: 'Aim').click unless page.has_css?('#activities-aims-collapse.show')
    within('#activities-aims-collapse') do
      aims.each { |aim| check "activities-aim-#{aim.id}" }
      find('input[type=submit]').click
    end
  end

  def choose_focuses(*focuses)
    within('#activities-focus-collapse') do
      focuses.each { |focus_option| check "activities-focus-#{focus_option.id}" }
      find('input[type=submit]').click
    end
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let!(:other_topic) { create(:label, label_type: :topic, name: 'Transport') }
    let!(:aim) { create(:label, label_type: :aim, name: 'Reduce electricity baseload') }
    let!(:other_aim) { create(:label, label_type: :aim, name: 'Reduce gas') }
    let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:focus_label) { create(:label, label_type: :focus, name: 'Heating') }
    let(:visit_path) { activities_path }
    let(:activity_subject_areas) { [] }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             topics: [heating], durations: [duration],
                             subject_areas: activity_subject_areas)
      create(:intervention_type, name: 'An action')
      create(:intervention_type, name: 'Insulate the loft', focuses: [focus_label])
      visit visit_path
    end

    it 'keeps the task type cards in the header with the filter bar below' do
      expect(page).to have_css('.container-fluid.adult #activities-task-type-form')
      expect(page).to have_css('#activities-filter-bar')
      expect(page).to have_css('.activities-results-band')
    end

    it 'puts the filters in a collapsible left navigation' do
      %w[Duration Subject Topic Aim].each do |heading|
        expect(page).to have_css('#activities-filter-nav a.nav-link', text: heading)
      end

      expect(page).to have_css('#activities-duration-collapse.show')
      expect(page).to have_no_css('#activities-subject-collapse.show')
      expect(page).to have_no_css('#activities-topics-collapse.show')
      expect(page).to have_no_css('#activities-aims-collapse.show')
    end

    context 'when searching' do
      let(:visit_path) { activities_path(search: 'Heating') }

      it 'shows a chip for the search term' do
        expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
      end
    end

    it 'lists the topics inside the collapsed topics section' do
      expect(page).to have_css("#activities-topic-#{heating.id}", visible: :all)
      expect(page).to have_css('#activities-topics-collapse', text: heating.name, visible: :all)
    end

    context 'when several sections have changes' do
      let(:subject_area) { create(:subject_area, name: 'Science', country: :england) }
      let(:activity_subject_areas) { [subject_area] }

      it 'applies them all with one Apply button' do
        within('#activities-duration-collapse') { check "activities-duration-#{duration.id}" }
        within('#activities-subject-collapse') { check "activities-subject-#{subject_area.id}" }
        within('#activities-duration-collapse') { find('input[type=submit]').click }

        expect(page).to have_css('#activities-selected-filters .btn', text: duration.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: subject_area.name)
      end
    end

    context 'with javascript', :js do
      it 'selects an aim from the aims section' do
        choose_aims(aim)

        expect(page).to have_current_path(/aim/)
        expect(page).to have_css('#activities-selected-filters .btn', text: aim.name)
        expect(page).to have_css('#activities-aims-collapse.show')
      end

      it 'gives the search field and dropdown filters a dark blue outline' do
        expect(page.evaluate_script(
                 "getComputedStyle(document.querySelector('#activities-search')).borderColor"
               )).to eq('rgb(25, 42, 82)')
        expect(page.evaluate_script(
                 "getComputedStyle(document.querySelector('#activities-country')).borderColor"
               )).to eq('rgb(25, 42, 82)')
        expect(page.evaluate_script(
                 "getComputedStyle(document.querySelector('#activities-stages')).borderColor"
               )).to eq('rgb(25, 42, 82)')
      end

      it 'closes the duration section' do
        find('a.nav-link', text: 'Duration').click
        expect(page).to have_no_css('#activities-duration-collapse.show')
      end

      context 'when viewing actions' do
        let(:visit_path) { activities_path(task_type: 'action') }

        it 'opens focus by default' do
          expect(page).to have_css('#activities-focus-collapse.show')
          expect(page).to have_css("#activities-focus-#{focus_label.id}")
        end
      end

      it 'selects a topic and an aim at the same time' do
        choose_topics(heating)
        expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)

        choose_aims(aim)

        expect(page).to have_current_path(/topic.*aim/)
        expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)
        expect(page).to have_css('#activities-selected-filters .btn', text: aim.name)
      end

      context 'when another activity has a topic' do
        before do
          create(:activity_type, name: 'Transport activity', activity_category: category,
                                 topics: [other_topic])
          visit visit_path
        end

        it 'selects multiple topics' do
          choose_topics(heating, other_topic)

          expect(page).to have_css('#activities-selected-filters .btn', text: heating.name)
          expect(page).to have_css('#activities-selected-filters .btn', text: other_topic.name)
          expect(page).to have_text('Heating activity')
          expect(page).to have_text('Transport activity')
        end
      end

      context 'when activities have aims' do
        before do
          ActivityType.find_by(name: 'Heating activity').update!(aims: [aim])
          create(:activity_type, name: 'Transport activity', activity_category: category,
                                 aims: [other_aim])
          visit visit_path
        end

        it 'selects multiple aims' do
          choose_aims(aim, other_aim)

          expect(page).to have_css('#activities-selected-filters .btn', text: aim.name)
          expect(page).to have_css('#activities-selected-filters .btn', text: other_aim.name)
          expect(page).to have_text('Heating activity')
          expect(page).to have_text('Transport activity')
        end
      end

      it 'starts from the default sections after a plain page load' do
        find('a.nav-link', text: 'Subject').click
        expect(page).to have_css('#activities-subject-collapse.show')

        page.refresh

        expect(page).to have_css('#activities-duration-collapse.show')
        expect(page).to have_no_css('#activities-subject-collapse.show')
      end

      context 'when actions have several focuses' do
        let(:lighting) { create(:label, label_type: :focus, name: 'Lighting') }
        let(:visit_path) { activities_path(task_type: 'action') }

        before do
          create(:intervention_type, name: 'Boiler upgrade', focuses: [focus_label])
          create(:intervention_type, name: 'LED swap', focuses: [lighting])
          visit visit_path
        end

        it 'selects multiple focuses' do
          choose_focuses(focus_label, lighting)

          expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
          expect(page).to have_css('#activities-selected-filters .btn', text: 'Lighting')
          expect(page).to have_text('Boiler upgrade')
          expect(page).to have_text('LED swap')
        end
      end

      it 'remembers which sections were open before the filter submitted' do
        find('a.nav-link', text: 'Topic').click
        expect(page).to have_css('#activities-topics-collapse.show')

        within('#activities-duration-collapse') do
          check "activities-duration-#{duration.id}"
          find('input[type=submit]', visible: :all).click
        end

        expect(page).to have_css('#activities-topics-collapse.show')
        expect(page).to have_css("#activities-topic-#{heating.id}", visible: :all)
      end

      context 'with malformed stored nav state' do
        before do
          page.execute_script(<<~JS)
            window.sessionStorage.setItem('activities-filter-nav-restore', '1');
            window.sessionStorage.setItem('activities-filter-nav-open', '42');
          JS
          page.refresh

          find('a.nav-link', text: 'Subject').click
          within('#activities-duration-collapse') do
            check "activities-duration-#{duration.id}"
            find('input[type=submit]', visible: :all).click
          end
        end

        it 'ignores malformed stored nav state' do
          expect(page).to have_css('#activities-subject-collapse.show')
        end
      end
    end

    it 'switches task type from the filter panel' do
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
