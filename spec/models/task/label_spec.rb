# frozen_string_literal: true

require 'rails_helper'

describe Task::Label do
  subject(:label) { create(:label) }

  describe 'validations' do
    it { expect(label).to validate_presence_of(:name) }
    it { expect(label).to validate_uniqueness_of(:name).scoped_to(:label_type) }
    it { expect(label).to validate_presence_of(:label_type) }
  end

  describe '.by_position' do
    let!(:last) { create(:label, label_type: :duration, name: 'Day or over', position: 5) }
    let!(:first) { create(:label, label_type: :duration, name: 'Under 30 mins', position: 1) }
    let!(:unpositioned) { create(:label, label_type: :duration, name: 'Anytime') }

    it 'orders by position and puts unpositioned labels last' do
      expect(described_class.of_type(:duration).by_position).to eq([first, last, unpositioned])
    end
  end

  describe '#short_name' do
    subject(:short_name) { label.short_name }

    context 'when the duration is known' do
      let(:label) { build(:label, label_type: :duration, name: 'Half a day') }

      it { expect(short_name).to eq('½ a day') }
    end

    context 'when the duration is unknown' do
      let(:label) { build(:label, label_type: :duration, name: 'One hour') }

      it { expect(short_name).to eq('One hour') }
    end

    context 'when the label is not a duration' do
      let(:label) { build(:label, label_type: :aim, name: 'Half a day') }

      it { expect(short_name).to eq('Half a day') }
    end
  end

  describe 'label types' do
    it 'are the types tasks can be classified with' do
      expect(described_class.label_types.keys).to contain_exactly('aim', 'duration', 'topic', 'focus')
    end
  end

  describe '.task_type' do
    it 'maps the activity label types to activity' do
      expect(described_class.task_type('aim')).to eq('activity')
    end

    it 'maps the action label types to action' do
      expect(described_class.task_type('focus')).to eq('action')
    end

    it 'returns nothing for an unknown label type' do
      expect(described_class.task_type('unknown')).to be_nil
    end

    it 'returns nothing when there is no label type' do
      expect(described_class.task_type(nil)).to be_nil
    end
  end

  describe 'usage' do
    context 'when the label is used by an activity' do
      let(:label) { create(:label, label_type: :aim) }

      before { create(:activity_type, aims: [label]) }

      it { expect(label.label_items.count).to eq(1) }
      it { expect(label.task_type).to eq('activity') }
    end

    context 'when the label is used by an action' do
      let(:label) { create(:label, label_type: :focus) }

      before { create(:intervention_type, focuses: [label]) }

      it { expect(label.label_items.count).to eq(1) }
      it { expect(label.task_type).to eq('action') }
    end
  end

  it_behaves_like 'a deletable record', 'This label is in use and cannot be deleted',
                  using_association: :aims do
    let(:record) { label }
    let(:record_in_use) { create(:activity_type, aims: [record]) }
  end
end
