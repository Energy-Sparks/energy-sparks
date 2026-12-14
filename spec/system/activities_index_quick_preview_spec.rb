# frozen_string_literal: true

require 'rails_helper'

describe 'activities index card quick preview', :js do
  def open_preview
    find('.layout-cards-task').hover
    find('.activities-quick-preview').click
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:stage) do
      create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england,
                              position: 2, lower_age: 7, upper_age: 11)
    end
    let(:subject_area) { create(:subject_area, name: 'Science', country: :england) }
    let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:topic) { create(:label, label_type: :topic, name: 'Renewable energy') }
    let(:aim) { create(:label, label_type: :aim, name: 'Understand energy') }
    let(:activity) do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             summary: 'This is the activity summary',
                             learning_stages: [stage], subject_areas: [subject_area],
                             durations: [duration], topics: [topic], aims: [aim])
    end
    let(:programme_type) { create(:programme_type, title: 'Solar Schools') }
    let(:activity_only_programme) { create(:programme_type, title: 'Activities only') }
    let(:action) { create(:intervention_type, name: 'An action') }

    before do
      Todo.create!(task: activity, assignable: programme_type)
      Todo.create!(task: action, assignable: programme_type)
      Todo.create!(task: activity, assignable: activity_only_programme)
    end

    it 'opens the activity details in a popover' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview

      within('.popover.activities-preview-activity') do
        expect(page).to have_text('Heating activity')
        expect(page).to have_text('This is the activity summary')
        expect(page).to have_text('Key stages')
      end
      expect(page).to have_current_path(/view_style=list/)
    end

    it 'lists each learning stage with its age range and the classifications' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview

      within('.popover.activities-preview-activity') do
        expect(page).to have_text('Key Stage 2 · Ages 7–11')
        expect(page).to have_text('Science')
        expect(page).to have_text('Under 30 mins')
      end
    end

    it 'lists the topics and aims' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview

      within('.popover.activities-preview-activity') do
        expect(page).to have_text('Topics')
        expect(page).to have_text('Renewable energy')
        expect(page).to have_text('Aims')
        expect(page).to have_text('Understand energy')
      end
    end

    it 'links to the programmes' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview

      within('.popover.activities-preview-activity') do
        expect(page).to have_text('Programmes')
        expect(page).to have_text(
          'This activity is part of the following programmes, which bring together related ' \
          'educational activities and school actions.'
        )
        expect(page).to have_link('Solar Schools')
        expect(page).to have_css('.activities-preview-count',
                                 text: '(1 educational activity · 1 school action)')
      end
    end

    it 'omits zero counts from the programme details' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview

      within('.popover') do
        within('.activities-preview-list li', text: 'Activities only') do
          expect(page).to have_text('(1 educational activity)')
          expect(page).to have_no_text('school action')
        end
      end
    end

    it 'links to the activity' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview

      within('.popover') { expect(page).to have_link('View full activity', count: 2) }
    end

    it 'closes the popover with its close button' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview
      within('.popover') { find('.activities-preview-close').click }

      expect(page).to have_no_css('.popover.show')
    end

    it 'closes the popover when clicking outside' do
      visit activities_path(layout: 'hybrid', view_style: 'list')

      open_preview
      expect(page).to have_css('.popover.show')

      find_by_id('activities-results-count').click

      expect(page).to have_no_css('.popover.show')
    end

    it 'shows the preview in the grid view' do
      visit activities_path(layout: 'hybrid')

      expect(page).to have_css('.image .activities-quick-preview', visible: :all)

      open_preview

      expect(page).to have_css('.popover.show')
      expect(page).to have_text('This is the activity summary')
    end
  end
end
