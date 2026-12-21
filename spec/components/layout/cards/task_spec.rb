# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Layout::Cards::Task, :include_url_helpers, type: :component do
  subject(:component) { described_class.new(**params) }

  let(:country) { :england }
  let(:params) do
    { id: 'custom-id', classes: 'extra-classes', task: task, country: country, show_summary: false }
  end

  let(:task) do
    create(:activity_type, score: 10, summary: 'Task summary',
                           learning_stages: [learning_stage],
                           subject_areas: [subject_area],
                           durations: [duration])
  end
  let(:learning_stage) do
    create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: country)
  end
  let(:subject_area) { create(:subject_area, name: 'Science', country: country) }
  let(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins') }

  shared_examples 'a task card with shared behavior' do
    it 'shows the task name' do
      expect(page).to have_text(task.name)
    end

    it 'does not show the summary by default' do
      expect(page).to have_no_text(task.summary)
    end

    it 'does not show a quick preview by default' do
      expect(page).to have_no_css('.activities-quick-preview')
    end

    it 'shows the points' do
      expect(page).to have_css('.footer', text: I18n.t('nav.points', count: task.score))
    end
  end

  context 'with an activity type' do
    before { render_inline(component) }

    it_behaves_like 'an application component' do
      let(:expected_classes) { 'extra-classes' }
      let(:expected_id) { 'custom-id' }
    end

    it_behaves_like 'a task card with shared behavior'

    it 'links the activity type' do
      expect(page).to have_css("a.stretched-link[href='#{activity_type_path(task)}']")
    end

    it 'shows the duration' do
      expect(page).to have_css('.footer', text: duration.name)
      expect(page).to have_css('.fa-clock')
    end
  end

  context 'with multiple durations' do
    let(:second_duration) { create(:label, label_type: :duration, name: '1-2 hrs') }
    let(:task) do
      create(:activity_type, durations: [duration, second_duration])
    end

    before { render_inline(component) }

    it 'shows the range' do
      expect(page).to have_css('.footer', text: '1-2 hrs to 30 mins')
    end
  end

  context 'with positioned durations attached out of order' do
    let(:short_duration) { create(:label, label_type: :duration, name: 'Under 30 mins', position: 1) }
    let(:long_duration) { create(:label, label_type: :duration, name: 'Over 1 hr', position: 3) }
    let(:task) do
      create(:activity_type, durations: [long_duration, short_duration])
    end

    before { render_inline(component) }

    it 'shows the range using the shortened duration names' do
      expect(page).to have_text('30 mins to 1 hr')
    end
  end

  context 'with durations that have long names' do
    let(:half_day) { create(:label, label_type: :duration, name: 'Half a day', position: 4) }
    let(:day_or_over) { create(:label, label_type: :duration, name: 'Day or over', position: 5) }
    let(:task) do
      create(:activity_type, durations: [day_or_over, half_day])
    end

    before { render_inline(component) }

    it 'shortens the range' do
      expect(page).to have_text('½ a day to a day')
    end
  end

  context 'when the range starts and ends at the same shortened duration' do
    let(:under_hour) { create(:label, label_type: :duration, name: 'Under 1 hr', position: 2) }
    let(:over_hour) { create(:label, label_type: :duration, name: 'Over 1 hr', position: 3) }
    let(:task) do
      create(:activity_type, durations: [under_hour, over_hour])
    end

    before { render_inline(component) }

    it 'says around an hour' do
      expect(page).to have_text('Around an hour')
    end
  end

  context 'when recommended' do
    let(:params) { super().merge(recommended: true) }

    before { render_inline(component) }

    it 'shows a recommended badge' do
      expect(page).to have_css('.image .badge', text: I18n.t('tasks.recommended'))
    end
  end

  context 'with new classifications' do
    before { render_inline(component) }

    it 'shows the learning stage' do
      expect(page).to have_css('.badge', text: learning_stage.abbreviation)
    end

    it 'shows the subject area' do
      expect(page).to have_css('.badge', text: subject_area.name)
    end
  end

  context 'with learning stages out of alphabetical order' do
    let(:country) { :scotland }
    let(:learning_stages) do
      [
        create(:learning_stage, name: 'Third Level', abbreviation: 'Third', country: country, position: 3),
        create(:learning_stage, name: 'First Level', abbreviation: 'First', country: country, position: 1),
        create(:learning_stage, name: 'Second Level', abbreviation: 'Second', country: country, position: 2)
      ]
    end
    let(:task) { create(:activity_type, learning_stages: learning_stages) }

    before { render_inline(component) }

    it 'sorts the stage badges by position' do
      expect(page.all('.badge.stage').map(&:text)).to eq(%w[First Second Third])
    end
  end

  context 'with the quick preview switched on' do
    before { render_inline(component) }

    let(:params) { super().merge(show_summary: false, quick_preview: true) }

    it 'renders the title and summary in the hidden preview' do
      expect(page).to have_css('.activities-preview-title', text: task.name, visible: :all)
      expect(page).to have_css('.activities-preview-summary', text: task.summary, visible: :all)
    end

    it 'lists each learning stage with its age range' do
      expect(page).to have_css('.activities-preview-heading', text: 'Key stages', visible: :all)
      expect(page).to have_css('.activities-preview-chip', text: 'Key Stage 1 · Ages 5–7',
                                                           visible: :all)
      expect(page).to have_css('.activities-preview-heading', text: 'Subjects', visible: :all)
      expect(page).to have_css('.activities-preview-heading', text: 'Duration', visible: :all)
    end

    it 'shows a quick preview control on the image' do
      expect(page).to have_css('.image .activities-quick-preview[aria-label="Quick look"]')
      expect(page).to have_css('.image .activities-quick-preview[data-bs-toggle="modal"]')
    end
  end

  context 'with active and inactive programmes in the quick preview' do
    let(:params) { super().merge(show_summary: false, quick_preview: true) }
    let(:active_programme) { create(:programme_type, title: 'Active programme') }
    let(:inactive_programme) { create(:programme_type, title: 'Inactive programme', active: false) }

    before do
      Todo.create!(task: task, assignable: active_programme)
      Todo.create!(task: task, assignable: inactive_programme)
      render_inline(component)
    end

    it 'links only active programmes' do
      expect(page).to have_link('Active programme', visible: :all)
      expect(page).to have_no_link('Inactive programme', visible: :all)
    end
  end

  context 'with the summary switched on' do
    before { render_inline(component) }

    let(:params) { super().merge(show_summary: true) }

    it 'shows the summary' do
      expect(page).to have_text(task.summary)
    end
  end

  context 'with an action' do
    before { render_inline(component) }

    let(:task_category) { create(:intervention_type_group, name: 'Building fabric') }
    let(:focus_label) { create(:label, label_type: :focus, name: 'Heating controls') }
    let(:task) do
      create(:intervention_type, score: 30, intervention_type_group: task_category,
                                 focuses: [focus_label])
    end

    it_behaves_like 'a task card with shared behavior'

    it 'links to the intervention type' do
      expect(page).to have_css("a.stretched-link[href='#{intervention_type_path(task)}']")
    end

    it 'shows the focus' do
      expect(page).to have_css('.badge.primary', text: focus_label.name)
    end

    it 'does not show the category' do
      expect(page).to have_no_css('.badge.primary', text: task_category.name)
    end

    it 'does not render activity classifications' do
      expect(page).to have_no_css('.badge', text: learning_stage.abbreviation)
    end
  end

  context 'with a Scottish activity' do
    before { render_inline(component) }

    let(:country) { :scotland }
    let(:learning_stage) do
      create(:learning_stage, name: 'First Level', abbreviation: 'First', country: :scotland)
    end
    let(:subject_area) { create(:subject_area, name: 'Social studies', country: :scotland) }
    let(:england_learning_stage) do
      create(:learning_stage, name: 'Key Stage 1', abbreviation: 'KS1', country: :england)
    end
    let(:england_subject_area) { create(:subject_area, name: 'Geography', country: :england) }
    let(:task) do
      create(:activity_type, score: 10, summary: 'Task summary',
                             learning_stages: [learning_stage, england_learning_stage],
                             subject_areas: [subject_area, england_subject_area],
                             durations: [duration])
    end

    it 'shows the learning stage abbreviation' do
      expect(page).to have_css('.badge', text: learning_stage.abbreviation)
    end

    it 'does not show learning stages for other countries' do
      expect(page).to have_no_css('.badge', text: england_learning_stage.abbreviation)
    end

    it 'does not show subject areas for other countries' do
      expect(page).to have_no_css('.badge', text: england_subject_area.name)
    end
  end

  context 'without a country' do
    before { render_inline(component) }

    let(:params) { { task: task } }

    it 'defaults to England' do
      expect(page).to have_css('.badge', text: learning_stage.abbreviation)
    end
  end

  describe '#initialize' do
    context 'with an unsupported country' do
      it 'raises an error' do
        expect { described_class.new(task: task, country: :france) }
          .to raise_error(ArgumentError, /not a permitted value/)
      end
    end

    context 'with an unsupported style' do
      it 'raises an error' do
        expect { described_class.new(task: task, style: :unknown) }
          .to raise_error(ArgumentError, /not a permitted value/)
      end
    end
  end
end
