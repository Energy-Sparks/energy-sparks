# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::DashboardMessages, :include_url_helpers, type: :component do
  subject(:component) do
    described_class.new(messageable:, current_user:)
  end

  let(:current_user) { create(:admin) }
  let!(:messageable) { create(:school) }

  context 'when rendering full component' do
    context 'with a message' do
      let(:message) { 'Hello message' }

      before do
        messageable.dashboard_messages.create(message:)
        render_inline component
      end

      it {
        expect(page).to have_no_text(
          "No message is currently set to display on dashboards for this #{messageable.model_name.human.downcase}"
        )
      }

      it { expect(page).to have_text(message) }
      it { expect(page).to have_css('.dashboard-message a', text: 'Edit') }
      it { expect(page).to have_css('.dashboard-message a', text: 'Delete') }

      it { expect(page).to have_css('.add-dashboard-message a', text: 'Add message') }
    end

    context 'with no message' do
      before { render_inline component }

      it {
        expect(page).to have_text(
          "No message is currently set to display on dashboards for this #{messageable.model_name.human.downcase}"
        )
      }

      it { expect(page).to have_css('.add-dashboard-message a', text: 'Add message') }
      it { expect(page).to have_no_css('.dashboard-message a', text: 'Edit') }
      it { expect(page).to have_no_css('.dashboard-message a', text: 'Delete') }
    end
  end

  context 'when rendering as an icon' do
    subject(:component) do
      described_class.new(messageable:, current_user:, style: :icon)
    end

    context 'with a message' do
      let(:message) { 'Hello message' }

      before do
        messageable.dashboard_messages.create(message:)
        render_inline component
      end

      it { expect(page).to have_link(href: polymorphic_path([:settings, messageable])) }
      it { expect(page).to have_css('span.text-bg-info .fa-info') }
    end

    context 'with no message' do
      before { render_inline component }

      it { expect(page).to have_link(href: polymorphic_path([:settings, messageable])) }
      it { expect(page).to have_css('span.bg-grey-light .fa-info') }
    end
  end
end
