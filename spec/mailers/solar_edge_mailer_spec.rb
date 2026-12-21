# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SolarEdgeMailer, :include_application_helper do
  include EmailHelpers

  let(:email) { ActionMailer::Base.deliveries.last }

  shared_examples 'an admin notification' do
    it {
      expect(last_email.subject).to \
        eq("[energy-sparks-unknown] Energy Sparks - SolarEdge Site Connected for #{installation.school.name}")
    }

    it { expect(last_email.to).to contain_exactly('operations@energysparks.uk') }
  end

  describe '#notify_admin' do
    before { described_class.notify_admin(installation).deliver_now }

    context 'with an existing solar edge site' do
      # rubocop:disable-next RSpec/LetSetup
      let!(:installation) { create(:solar_edge_installation, created_at: Time.zone.yesterday) }

      it_behaves_like 'an admin notification'

      it {
        expect(last_email.html_part.decoded).to include('This is an existing SolarEdge site')
      }
    end

    context 'with a new existing solar edge site' do
      # rubocop:disable-next RSpec/LetSetup
      let!(:installation) { create(:solar_edge_installation) }

      it_behaves_like 'an admin notification'

      it {
        expect(last_email.html_part.decoded).to include('This is a newly created SolarEdge site')
      }
    end

    context 'with a site name and incorrect postcode' do
      let!(:installation) do
        create(:solar_edge_installation, information: {
                 site_details: {
                   name: 'Shiny New Site',
                   location: {
                     zip: 'ABC 123'
                   }
                 }
               })
      end

      it_behaves_like 'an admin notification'

      it {
        expect(last_email.html_part.decoded).to include('Shiny New Site')
      }

      it {
        expect(last_email.html_part.decoded).to include('The SolarEdge site postcode is ABC 123')
      }

      it {
        expect(last_email.html_part.decoded).to include('This does not match the school postcode ' \
                                                        "of #{installation.school.postcode}")
      }
    end
  end
end
