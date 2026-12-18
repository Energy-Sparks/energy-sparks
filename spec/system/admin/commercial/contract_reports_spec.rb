# frozen_string_literal: true

require 'rails_helper'

shared_examples 'a filtered contract list' do
  let(:filter_date) { nil }

  it { expect(page).to have_field(:date) }

  context 'when applying a filter', :js do
    before do
      set_date('#filters_date', filter_date)
      click_on 'Filter'
    end

    it 'filters the view' do
      within('#contracts-table') do
        expect(page).to have_no_text(filtered_contract.name)
      end
    end
  end
end

describe 'contract reports', :include_application_helper do
  let(:user) { create(:admin) }

  before do
    sign_in(user)
    visit admin_commercial_path
  end

  context 'with current' do
    let!(:contract) { create(:commercial_contract) }

    before { click_on 'Current Contracts' }

    it { expect(page).to have_no_field(:date) }

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end
  end

  context 'with expired' do
    let!(:contract) { create(:commercial_contract, :expired) }

    before { click_on 'Expired Contracts' }

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end

    it_behaves_like 'a filtered contract list' do
      let(:filter_date) { (contract.end_date - 1).strftime('%d/%m/%Y') }
      let(:filtered_contract) { contract }
    end
  end

  context 'with expiring' do
    let!(:contract) { create(:commercial_contract, end_date: Time.zone.tomorrow) }

    before { click_on 'Expiring Contracts' }

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end

    it_behaves_like 'a filtered contract list' do
      let(:filter_date) { Time.zone.yesterday.strftime('%d/%m/%Y') }
      let(:filtered_contract) { contract }
    end
  end

  context 'with recent' do
    let!(:contract) { create(:commercial_contract) }

    before { click_on 'Recently Added Contracts' }

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end

    it_behaves_like 'a filtered contract list' do
      let(:filter_date) { Time.zone.tomorrow.strftime('%d/%m/%Y') }
      let(:filtered_contract) { contract }
    end
  end

  context 'with provisional' do
    let!(:contract) { create(:commercial_contract, status: :provisional) }

    before { click_on 'Provisional Contracts' }

    it { expect(page).to have_no_field(:date) }

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end
  end

  context 'with future' do
    let!(:contract) { create(:commercial_contract, :future) }

    before { click_on 'Future Contracts' }

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end

    it_behaves_like 'a filtered contract list' do
      let(:filter_date) { (contract.start_date + 1).strftime('%d/%m/%Y') }
      let(:filtered_contract) { contract }
    end
  end

  context 'with over licensed' do
    let!(:contract) { create(:commercial_contract, number_of_schools: 2) }

    before do
      create_list(:commercial_licence, 5, contract:)
      click_on 'Over Licensed Contracts'
    end

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end
  end

  context 'with overlapping' do
    let!(:contract_one) do
      create(:commercial_contract, start_date: Date.new(2024, 1, 1), end_date: Date.new(2024, 12, 31))
    end

    let!(:contract_two) do
      create(:commercial_contract,
             contract_holder: contract_one.contract_holder,
             start_date: Date.new(2024, 6, 1),
             end_date: Date.new(2025, 12, 31))
    end

    before do
      click_on 'Overlapping Contracts'
    end

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract_one.name)
        expect(page).to have_text(contract_two.name)
      end
    end
  end

  context 'with lapsing' do
    let!(:contract) { create(:commercial_contract, :expiring) }

    before do
      click_on 'Lapsing Contracts'
    end

    it 'shows the contract' do
      within('#contracts-table') do
        expect(page).to have_text(contract.name)
      end
    end
  end
end
