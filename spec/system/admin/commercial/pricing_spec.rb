require 'rails_helper'

describe 'pricing calculator', :include_application_helper do
  let!(:product) { create(:commercial_product, default_product: true) }

  before do
    sign_in(create(:admin))
    visit admin_commercial_path
  end

  context 'when using the contract price calculator' do
    context 'when calculating a product price' do
      before { click_on 'Contract price calculator' }

      it { expect(page).to have_text('Price Calculator') }
      it { expect(page).to have_select('Product', selected: product.name) }

      context 'with default options' do
        before { click_on 'Calculate' }

        it { expect(page).to have_text("Calculation based on the default pricing defined in #{product.name}") }

        it_behaves_like 'it contains the expected data table', sortable: false, aligned: false do
          let(:table_id) { '#pricing-table' }
          let(:expected_header) do
            [
              ['', 'Cost']
            ]
          end
          let(:expected_rows) do
            [
              ['Base Price', format_price(product.small_school_price)],
              ['Metering Fee', format_price(0.0)],
              ['Private Account Fee', format_price(0.0)],
              ['Total Price', format_price(product.small_school_price)]
            ]
          end
        end
      end
    end

    context 'when calculating a contract price' do
      let!(:contract) { create(:commercial_contract, agreed_school_price: 500.0) }

      before { click_on 'Contract price calculator' }

      it { expect(page).to have_text('Price Calculator') }
      it { expect(page).to have_select('Product', selected: product.name) }
      it { expect(page).to have_no_field('Start date') }

      context 'when the contract is selected', :js do
        before do
          select contract.name, from: 'Contract'
          click_on 'Calculate'
        end

        it {
          expect(page).to have_text("Calculation based on pricing defined in #{contract.name} for the #{contract.product.name} product")
        }

        it { expect(page).to have_no_field('Start date') }

        it_behaves_like 'it contains the expected data table', sortable: false, aligned: false do
          let(:table_id) { '#pricing-table' }
          let(:expected_header) do
            [
              ['', 'Cost']
            ]
          end
          let(:expected_rows) do
            [
              ['Base Price', format_price(contract.agreed_school_price)],
              ['Metering Fee', format_price(0.0)],
              ['Private Account Fee', format_price(0.0)],
              ['Total Price', format_price(contract.agreed_school_price)]
            ]
          end
        end

        # rubocop:disable-next RSpec/NestedGroups
        context 'when the contract has custom terms' do
          let!(:contract) do
            create(:commercial_contract, :custom, licence_years: 2.0)
          end

          it { expect(page).to have_text('Custom contract') }
        end
      end

      context 'when selecting a pro rata contract that has been invoiced', :js do
        let!(:contract) do
          created = create(:commercial_contract, invoice_terms: :pro_rata, agreed_school_price: 500.0)
          create(:commercial_invoice, contract: created)
          created
        end

        before do
          select contract.name, from: 'Contract'
        end

        it 'displays the additional field and text' do
          expect(page).to have_text('this contract is specified as being pro-rata')
          expect(page).to have_field('Start date')
        end

        # rubocop:disable-next RSpec/NestedGroups
        context 'when setting a date' do
          before do
            set_date('#pricing_start_date', contract.end_date.strftime('%d/%m/%Y'))
            click_on 'Calculate'
          end

          it_behaves_like 'it contains the expected data table', sortable: false, aligned: false do
            let(:table_id) { '#pricing-table' }
            let(:expected_header) do
              [
                ['', 'Cost']
              ]
            end
            let(:expected_rows) do
              [
                ['Base Price', format_price(contract.agreed_school_price / 365)],
                ['Metering Fee', format_price(0.0)],
                ['Private Account Fee', format_price(0.0)],
                ['Total Price', format_price(contract.agreed_school_price / 365)]
              ]
            end
          end
        end
      end
    end
  end

  context 'when using the pro rata calculator' do
    before { click_on 'Pro rata price calculator' }

    it { expect(page).to have_text('Pro Rata Price Calculator') }
    it { expect(page).to have_link(product.name, href: admin_commercial_product_path(product)) }

    context 'with default options' do
      before { click_on 'Calculate' }

      it_behaves_like 'it contains the expected data table', sortable: false, aligned: false do
        let(:table_id) { '#pricing-table' }
        let(:expected_header) do
          [
            ['', 'Cost']
          ]
        end
        let(:expected_rows) do
          [
            ['Base Price', format_price(product.mat_price)],
            ['Metering Fee', format_price(0.0)],
            ['Private Account Fee', format_price(0.0)],
            ['Total Price', format_price(product.mat_price)]
          ]
        end
      end
    end

    context 'with a one day period and a private account', :js do
      before do
        set_date('#pricing_start_date', '01/01/2026')
        set_date('#pricing_end_date', '01/01/2026')
        check('Private account')
        click_on 'Calculate'
      end

      it_behaves_like 'it contains the expected data table', sortable: false, aligned: false do
        let(:table_id) { '#pricing-table' }
        let(:expected_header) do
          [
            ['', 'Cost']
          ]
        end
        let(:expected_rows) do
          [
            ['Base Price', format_price(product.mat_price / 365)],
            ['Metering Fee', format_price(0.0)],
            ['Private Account Fee', format_price(product.private_account_fee / 365)],
            ['Total Price', format_price((product.private_account_fee + product.mat_price) / 365)]
          ]
        end
      end
    end
  end
end
