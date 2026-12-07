# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Forms::FilterButton, type: :component do
  subject(:component) do
    described_class.new(title: 'Activities', description: 'Things to do', icon: 'book-open',
                        url: '/activities', selected: selected)
  end

  let(:selected) { false }

  before { render_inline(component) }

  it { expect(page).to have_link(href: '/activities') }
  it { expect(page).to have_text('Activities') }
  it { expect(page).to have_text('Things to do') }
  it { expect(page).to have_css('a.forms-filter-button.card.h-100') }

  context 'when not selected' do
    it { expect(page).to have_no_css('a.forms-filter-button.selected') }
  end

  context 'when selected' do
    let(:selected) { true }

    it { expect(page).to have_css('a.forms-filter-button.selected.border-success.bg-teal-pale') }
  end
end
