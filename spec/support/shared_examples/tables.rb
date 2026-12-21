# frozen_string_literal: true

RSpec.shared_examples 'it contains the expected data table' do |sortable: true, aligned: true, rows: true, tfoot: false,
                                                                focus: false|
  let(:expected_rows) { nil }
  let(:expected_footer_rows) { nil }

  def expect_table_sorting(sortable)
    selector = "#{table_id}.table-sorted, #{table_id}.table-paged"
    sortable ? (expect(page).to have_css(selector)) : (expect(page).to have_no_css(selector))
  end

  def expect_table_alignment(aligned)
    body_rows = page.find("#{table_id} > tbody").find_all('tr')
    body_rows.each do |tr|
      td_cells = tr.find_all('td')[(aligned == true ? 1 : aligned)..] || []
      td_cells.each do |td|
        expect(td[:class].to_s.split).to include(/^text-(right|end)$/)
      end
    end
  end

  def expect_table_headers
    header_rows = page.find("#{table_id} > thead").all('tr')
    actual_header = header_rows.map do |tr|
      tr.find_all('th').map { |th| th.text.strip }
    end
    expect(actual_header).to eq(expected_header)
  end

  def expect_table_rows(section, expected)
    body_rows = page.find("#{table_id} > #{section}").find_all('tr')
    actual_rows = body_rows.map do |tr|
      tr.find_all('td').map { |td| td.text.gsub(/\s+/, ' ').strip }
    end
    expect(actual_rows).to eq(expected)
  end

  it 'has the expected table', :aggregate_failures, **(focus ? { focus: true } : {}) do
    expect_table_sorting(sortable)
    expect_table_alignment(aligned) if aligned
    expect_table_headers
    expect_table_rows('tbody', expected_rows) if rows
    expect_table_rows('tfoot', expected_footer_rows) if tfoot
  end
end
