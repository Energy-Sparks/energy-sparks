# frozen_string_literal: true

require 'rails_helper'

describe 'activities index card quick preview', :js do
  def open_preview
    find('.layout-cards-task').hover
    find('.activities-quick-preview').click
    expect(page).to have_css('.modal.show:focus')
  end

  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:stage) do
      create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england,
                              position: 2, lower_age: 7, upper_age: 11)
    end
    let(:subject_area) { create(:subject_area, name: 'Science', country: :england) }
    let(:activity) do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             summary: 'This is the activity summary',
                             learning_stages: [stage], subject_areas: [subject_area],
                             durations: [create(:label, label_type: :duration, name: 'Under 30 mins')],
                             topics: [create(:label, label_type: :topic, name: 'Renewable energy')],
                             aims: [create(:label, label_type: :aim, name: 'Understand energy')])
    end
    let(:programme_type) { create(:programme_type, title: 'Solar Schools') }
    let(:activity_only_programme) { create(:programme_type, title: 'Activities only') }
    let(:action) { create(:intervention_type, name: 'An action') }

    let(:view_style) { 'list' }
    let(:extra_topics) { [] }

    before do
      Todo.create!(task: activity, assignable: programme_type)
      Todo.create!(task: action, assignable: programme_type)
      Todo.create!(task: activity, assignable: activity_only_programme)
      activity.topics.concat(extra_topics)
      visit activities_path(view_style: view_style)
    end

    it 'opens the activity details in a modal' do
      open_preview

      within('.modal.show.activities-preview-activity') do
        expect(page).to have_text('Heating activity')
        expect(page).to have_text('This is the activity summary')
        expect(page).to have_text('Key stages')
      end
      expect(page).to have_current_path(/view_style=list/)
    end

    it 'lists each learning stage with its age range and the classifications' do
      open_preview

      within('.modal.show.activities-preview-activity') do
        expect(page).to have_text('Key Stage 2 · Ages 7–11')
        expect(page).to have_text('Science')
        expect(page).to have_text('Under 30 mins')
      end
    end

    it 'lists the topics and aims' do
      open_preview

      within('.modal.show.activities-preview-activity') do
        expect(page).to have_text('Topics')
        expect(page).to have_text('Renewable energy')
        expect(page).to have_text('Aims')
        expect(page).to have_text('Understand energy')
      end
    end

    it 'links to the programmes' do
      open_preview

      within('.modal.show.activities-preview-activity') do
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
      open_preview

      within('.modal.show') do
        within('.activities-preview-list li', text: 'Activities only') do
          expect(page).to have_text('(1 educational activity)')
          expect(page).to have_no_text('school action')
        end
      end
    end

    it 'links to the activity' do
      open_preview

      within('.modal.show') { expect(page).to have_link('View activity', count: 2) }
    end

    it 'closes the modal with its close button' do
      open_preview
      within('.modal.show') { find('.activities-preview-close').click }

      expect(page).to have_no_css('.modal.show')
    end

    context 'when clicking the backdrop' do
      before do
        find('.layout-cards-task').hover
        find('.activities-quick-preview').click
        find('.modal.show:focus')
      end

      it 'closes the modal' do
        page.driver.browser.action.move_to_location(2, 2).click.perform

        expect(page).to have_no_css('.modal.show')
      end
    end

    context 'when showing the grid view' do
      let(:view_style) { 'grid' }

      it 'shows the preview' do
        expect(page).to have_css('.image .activities-quick-preview', visible: :all)

        open_preview

        expect(page).to have_css('.modal.show')
        expect(page).to have_text('This is the activity summary')
      end
    end

    context 'when the preview content is taller than the viewport' do
      let(:extra_topics) { create_list(:label, 10, label_type: :topic) }
      let(:original_window_size) { page.current_window.size }

      before do
        original_window_size
        find('.layout-cards-task').hover
        find('.activities-quick-preview').click
        find('.modal.show:focus')
        page.current_window.resize_to(1000, 500)
        find('.modal.show')
      end

      after { page.current_window.resize_to(*original_window_size) }

      it 'keeps the footer visible while the middle scrolls' do
        expect(page.evaluate_script(<<~JS)).to be(true)
          (() => {
            const footer = document.querySelector('.modal.show .activities-preview > :last-child');
            const rect = footer.getBoundingClientRect();
            return rect.top >= 0 && rect.bottom <= window.innerHeight;
          })()
        JS
        expect(page.evaluate_script(<<~JS)).to be(true)
          (() => {
            const scroll = document.querySelector('.modal.show .activities-preview .overflow-y-auto');
            return scroll.scrollHeight > scroll.clientHeight;
          })()
        JS
      end
    end
  end
end
