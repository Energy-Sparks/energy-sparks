# frozen_string_literal: true

require 'rails_helper'

describe 'schools/advice/_comparison_with_benchmark_table' do
  [
    { description: 'no savings metric', savings: nil, expected: '-' },
    { description: 'a missing savings amount', savings: CombinedUsageMetric.new, expected: '-' },
    { description: 'zero savings', savings: CombinedUsageMetric.new(gbp: 0), expected: '-' },
    { description: 'negative savings', savings: CombinedUsageMetric.new(gbp: -100), expected: '-' },
    { description: 'positive savings', savings: CombinedUsageMetric.new(gbp: 100), expected: '£100' }
  ].each do |test_case|
    context "with #{test_case[:description]}" do
      before do
        usage = CombinedUsageMetric.new(kwh: 1000, gbp: 100, co2: 200)
        render partial: 'schools/advice/comparison_with_benchmark_table',
               locals: {
                 table_id: 'benchmark-comparison-table',
                 columns: [
                   { key: :kwh, label: I18n.t('advice_pages.tables.columns.annual_usage_kwh') },
                   { key: :co2, label: I18n.t('advice_pages.tables.columns.annual_usage_co2') },
                   { key: :£, label: I18n.t('advice_pages.tables.columns.annual_usage_gbp') }
                 ],
                 rows: [
                   { label: 'Your school', usage:, savings: nil },
                   { label: 'Well managed', usage:, savings: test_case[:savings] },
                   { label: 'Exemplar', usage:, savings: test_case[:savings] }
                 ],
                 savings_label: I18n.t('advice_pages.tables.columns.estimated_savings_gbp')
               }
      end

      it_behaves_like 'it contains the expected data table', sortable: false do
        let(:table_id) { '#benchmark-comparison-table' }
        let(:page) { Capybara.string(rendered) }
        let(:expected_header) do
          [['', 'Annual usage (kWh)', 'Annual co2 (kg/CO2)', 'Annual cost (£)', 'Estimated saving (£)']]
        end
        let(:expected_rows) do
          [['Your school', '1,000', '200', '£100', '-'],
           ['Well managed', '1,000', '200', '£100', test_case[:expected]],
           ['Exemplar', '1,000', '200', '£100', test_case[:expected]]]
        end
      end
    end
  end
end
