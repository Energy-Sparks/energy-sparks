# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Activities::FilterState do
  subject(:state) do
    described_class.from_params(params, country: 'england', task_type:, sort:)
  end

  let(:params) { {} }
  let(:task_type) { 'activity' }
  let(:sort) { 'name_asc' }

  let!(:stage) { create(:learning_stage, country: :england) }
  let!(:topic) { create(:label, label_type: :topic, name: 'Renewable energy') }
  let!(:aim) { create(:label, label_type: :aim, name: 'Understand energy') }
  let!(:duration) { create(:label, label_type: :duration, name: 'Under 30 mins', position: 1) }
  let!(:subject_area) { create(:subject_area, country: :england, name: 'Science') }

  describe 'view style' do
    it 'defaults to the regular grid style' do
      expect(state.view_style).to eq('grid')
      expect(state.card_style).to eq(:regular)
      expect(state.list_view?).to be(false)
      expect(state.compact_view?).to be(false)
    end

    context 'with a list view style' do
      let(:params) { { view_style: 'list' } }

      it 'uses the list card style' do
        expect(state.view_style).to eq('list')
        expect(state.card_style).to eq(:list)
        expect(state.list_view?).to be(true)
      end
    end

    context 'with a compact view style' do
      let(:params) { { view_style: 'compact' } }

      it 'uses the compact card style' do
        expect(state.view_style).to eq('compact')
        expect(state.card_style).to eq(:compact)
        expect(state.compact_view?).to be(true)
      end
    end

    context 'with an unknown view style' do
      let(:params) { { view_style: 'gallery' } }

      it 'falls back to the grid style' do
        expect(state.view_style).to eq('grid')
        expect(state.card_style).to eq(:regular)
      end
    end
  end

  describe 'search' do
    context 'with surrounding whitespace' do
      let(:params) { { search: '  Heating  ' } }

      it 'strips the search term' do
        expect(state.search).to eq('Heating')
      end
    end
  end

  describe 'selections' do
    let(:params) do
      {
        learning_stages: [stage.id.to_s, 'stale'],
        subject: [subject_area.id.to_s],
        duration: [duration.id.to_s],
        topic: [topic.id.to_s, '999999'],
        aim: [aim.id.to_s]
      }
    end

    it 'keeps only valid selections for activities' do
      expect(state.selected_learning_stages).to eq([stage])
      expect([state.selected_subjects, state.selected_durations, state.selected_topics,
              state.selected_aims]).to eq([[subject_area], [duration], [topic], [aim]])
      expect(state.selected_focuses).to eq([])
    end

    it 'groups the non-empty label dimensions for AND filtering' do
      expect(state.label_groups).to eq([[topic], [aim]])
    end

    context 'with no selections' do
      let(:params) { {} }

      it 'has no label groups' do
        expect(state.label_groups).to eq([])
      end
    end

    context 'when viewing actions' do
      let(:task_type) { 'action' }
      let(:params) { { focus: [focus_label.id.to_s], topic: [topic.id.to_s] } }
      let!(:focus_label) { create(:label, label_type: :focus, name: 'Curriculum') }

      it 'groups the focus labels and ignores activity labels' do
        expect(state.selected_focuses).to eq([focus_label])
        expect(state.selected_topics).to eq([])
        expect(state.label_groups).to eq([[focus_label]])
      end
    end
  end

  describe 'any_selected?' do
    it 'is false with no search or filters' do
      expect(state.any_selected?).to be(false)
    end

    context 'with a search term' do
      let(:params) { { search: 'Heating' } }

      it { expect(state.any_selected?).to be(true) }
    end

    context 'with a selected label' do
      let(:params) { { topic: [topic.id.to_s] } }

      it { expect(state.any_selected?).to be(true) }
    end

    context 'with a selected learning stage' do
      let(:params) { { learning_stages: [stage.id.to_s] } }

      it { expect(state.any_selected?).to be(true) }
    end
  end

  describe '#to_params' do
    let(:params) { { search: 'Heating', topic: [topic.id.to_s] } }

    it 'returns the whole filter state' do
      expect(state.to_params).to eq(
        task_type: 'activity',
        sort: 'name_asc',
        country: 'england',
        view_style: 'grid',
        learning_stages: [],
        duration: [],
        subject: [],
        topic: [topic.id],
        aim: [],
        focus: [],
        search: 'Heating'
      )
    end

    context 'with no search term' do
      let(:params) { {} }

      it 'omits the search and applies overrides' do
        expect(state.to_params(view_style: 'list')).to eq(
          task_type: 'activity',
          sort: 'name_asc',
          country: 'england',
          view_style: 'list',
          learning_stages: [],
          duration: [],
          subject: [],
          topic: [],
          aim: [],
          focus: []
        )
      end
    end
  end

  describe '#toggle_params' do
    let(:params) { { topic: [topic.id.to_s], subject: [subject_area.id.to_s] } }
    let!(:unselected_subject) { create(:subject_area, country: :england, name: 'Maths') }

    it 'adds an unselected option' do
      expect(state.toggle_params(:subject, unselected_subject)).to eq(
        subject: [subject_area.id, unselected_subject.id]
      )
    end

    it 'removes a selected option' do
      expect(state.toggle_params(:topic, topic)).to eq(topic: [])
    end
  end

  describe '#cleared_params' do
    it 'clears the named filters, labels and search' do
      expect(state.cleared_params(:learning_stages, :duration)).to eq(
        learning_stages: [],
        duration: [],
        topic: [],
        aim: [],
        focus: [],
        search: ''
      )
    end
  end
end
