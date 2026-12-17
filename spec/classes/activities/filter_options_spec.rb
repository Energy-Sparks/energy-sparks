# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Activities::FilterOptions do
  describe 'available options' do
    subject(:options) do
      described_class.new(task_type: task_type, country: 'england', params: {})
    end

    let(:task_type) { 'activity' }
    let!(:stage) { create(:learning_stage, country: :england) }
    let!(:topic) { create(:label, label_type: :topic, name: 'Renewable energy') }
    let!(:aim) { create(:label, label_type: :aim, name: 'Understand energy') }
    let!(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins', position: 1) }
    let!(:subject_area) { create(:subject_area, country: :england, name: 'Science') }

    before do
      create(:learning_stage, country: :scotland)
      create(:subject_area, country: :scotland, name: 'Maths')
    end

    context 'when viewing activities' do
      before { create(:label, label_type: :focus, name: 'Curriculum') }

      it 'offers the learning stages for the current country' do
        expect(options.learning_stages).to eq([stage])
      end

      it 'offers the subject areas for the current country' do
        expect(options.subjects).to eq([subject_area])
      end

      it 'offers the activity labels but no focus labels' do
        expect([options.topics, options.aims, options.durations, options.focuses])
          .to eq([[topic], [aim], [duration], []])
      end
    end

    context 'when viewing actions' do
      let(:task_type) { 'action' }

      before { create(:label, label_type: :focus, name: 'Curriculum') }

      it 'offers only focus labels' do
        expect(options.focuses.map(&:name)).to eq(['Curriculum'])
        expect([options.learning_stages, options.subjects, options.topics, options.aims,
                options.durations]).to eq([[], [], [], [], []])
      end
    end
  end

  describe 'selecting requested options' do
    context 'when viewing activities' do
      subject(:options) do
        described_class.new(task_type: 'activity', country: 'england', params:)
      end

      let(:params) do
        {
          learning_stages: [stage.id.to_s, other_stage.id.to_s, 'stale'],
          subject: [subject_area.id.to_s, other_subject_area.id.to_s],
          duration: duration.id.to_s,
          topic: ['', '999999', topic.id.to_s],
          aim: [aim.id.to_s],
          focus: ['999999']
        }
      end
      let!(:stage) { create(:learning_stage, country: :england) }
      let!(:other_stage) { create(:learning_stage, country: :scotland) }
      let!(:subject_area) { create(:subject_area, country: :england, name: 'Science') }
      let!(:other_subject_area) { create(:subject_area, country: :scotland, name: 'Maths') }
      let!(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins', position: 1) }
      let!(:topic) { create(:label, label_type: :topic, name: 'Renewable energy') }
      let!(:aim) { create(:label, label_type: :aim, name: 'Understand energy') }

      it 'keeps offered options for the current country and ignores the rest' do
        expect(options.selected_learning_stages).to eq([stage])
        expect([options.selected_subjects, options.selected_durations, options.selected_topics,
                options.selected_aims]).to eq([[subject_area], [duration], [topic], [aim]])
      end
    end

    context 'when viewing actions' do
      subject(:options) do
        described_class.new(task_type: 'action', country: 'england', params:)
      end

      let(:params) { { focus: [focus_label.id.to_s], topic: [topic.id.to_s] } }
      let!(:focus_label) { create(:label, label_type: :focus, name: 'Curriculum') }
      let!(:topic) { create(:label, label_type: :topic, name: 'Renewable energy') }

      it 'selects focus labels and ignores activity labels' do
        expect(options.selected_focuses).to eq([focus_label])
        expect([options.selected_topics, options.selected_learning_stages, options.selected_subjects])
          .to eq([[], [], []])
      end
    end
  end
end
