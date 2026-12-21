# frozen_string_literal: true

require 'rails_helper'

describe 'schools/advice/base_long_term/_comparison_with_benchmark_table' do
  %i[electricity gas].each do |fuel_type|
    context "with #{fuel_type}" do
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
            render partial: 'schools/advice/base_long_term/comparison_with_benchmark_table',
                   locals: { fuel_type:, annual_usage: usage, vs_benchmark: usage, vs_exemplar: usage,
                             estimated_savings_vs_benchmark: test_case[:savings],
                             estimated_savings_vs_exemplar: test_case[:savings] }
          end

          it_behaves_like 'it contains the expected data table', sortable: false do
            let(:table_id) { '#long-term-benchmark-comparison-table' }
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
  end
end
