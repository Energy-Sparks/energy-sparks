# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Forms::FilterButton, type: :component do
  subject(:component) do
    described_class.new(title: 'Activities', description: 'Things to do', icon: 'book-open',
                        name: :task_type, value: 'activity', selected: selected)
  end

  let(:selected) { false }

  before { render_inline(component) }

  it { expect(page).to have_text('Activities') }
  it { expect(page).to have_text('Things to do') }
  it { expect(page).to have_css('label.forms-filter-button.btn.h-100') }
  it { expect(page).to have_css("input[type=radio][name='task_type'][value='activity']", visible: :all) }

  context 'when not selected' do
    it { expect(page).to have_css('label.forms-filter-button.btn-secondary') }
    it { expect(page).to have_no_css('label.forms-filter-button.btn-primary') }
    it { expect(page).to have_no_checked_field('Activities', visible: :all) }
  end

  context 'when selected' do
    let(:selected) { true }

    it { expect(page).to have_css('label.forms-filter-button.btn-primary') }
    it { expect(page).to have_no_css('label.forms-filter-button.btn-secondary') }
    it { expect(page).to have_checked_field('Activities', visible: :all) }
  end

  context 'with a url instead of a radio' do
    subject(:component) do
      described_class.new(title: 'Activities', description: 'Things to do', icon: 'book-open',
                          url: '/activities', selected: false)
    end

    it { expect(page).to have_link(href: '/activities') }
    it { expect(page).to have_no_field('task_type', visible: :all) }
  end

  context 'with the activity variant' do
    subject(:component) do
      described_class.new(title: 'Activities', description: 'Things to do', icon: 'book-open',
                          name: :task_type, value: 'activity', selected: selected, variant: :activity)
    end

    it { expect(page).to have_css('label.forms-filter-button.activity') }
    it { expect(page).to have_css('.forms-filter-button .icon-wrap.bg-yellow-medium.text-white') }

    context 'when selected' do
      let(:selected) { true }

      it { expect(page).to have_css('.forms-filter-button .icon-wrap.bg-white.text-yellow-medium') }
    end
  end

  context 'with the action variant' do
    subject(:component) do
      described_class.new(title: 'Actions', description: 'Things to do', icon: 'school',
                          name: :task_type, value: 'action', selected: selected, variant: :action)
    end

    it { expect(page).to have_css('label.forms-filter-button.action') }
    it { expect(page).to have_css('.forms-filter-button .icon-wrap.bg-blue-bright.text-white') }

    context 'when selected' do
      let(:selected) { true }

      it { expect(page).to have_css('.forms-filter-button .icon-wrap.bg-white.text-blue-bright') }
    end
  end
end
