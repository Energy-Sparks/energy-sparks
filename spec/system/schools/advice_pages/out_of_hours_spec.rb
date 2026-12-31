# frozen_string_literal: true

require 'rails_helper'

shared_examples 'an out of hours advice page' do |gas_specific: false|
  let(:reading_start_date) { 1.year.ago }
  let(:reading_end_date) { Time.zone.today }
  let(:key) { :"#{fuel_type}_out_of_hours" }
  let(:advice_path) { polymorphic_path([school, :advice, fuel_type, :out_of_hours]) }

  let(:school) do
    create(:school, :with_basic_configuration_single_meter_and_tariffs,
           fuel_type:,
           reading_start_date:,
           reading_end_date:,
           calendar: create(:calendar, calendar_type: :school)) # create empty calendar initially, see nested tests
  end

  before { create(:advice_page, key:, fuel_type:) }

  shared_examples 'an out of hours advice page tab' do |tab:|
    it_behaves_like 'an advice page tab', tab: do
      let(:advice_page) { AdvicePage.find_by(key:) }
      let(:expected_page_title) { "Out of school hours #{fuel_type} use" }
    end
  end

  it_behaves_like 'it responds to HEAD requests' do
    let(:advice_page) { AdvicePage.find_by(key:) }
  end

  context 'when a school admin' do
    before do
      sign_in(create(:school_admin, school:))
      visit advice_path
    end

    context 'with the default tab' do
      it_behaves_like 'an out of hours advice page tab', tab: 'Insights'
    end

    context "when on the 'Insights' tab" do
      before { click_on 'Insights' }

      it_behaves_like 'an out of hours advice page tab', tab: 'Insights'

      it 'includes introduction' do
        expect(page).to have_text(I18n.t("advice_pages.#{fuel_type}_out_of_hours.insights.title"))
      end

      it 'includes recommendations section' do
        expect(page).to have_text(I18n.t('advice_pages.insights.recommendations.title'))
      end

      if gas_specific
        context 'with all zero readings' do
          let(:reading_start_date) { 7.days.ago }

          let(:school) do
            create(:school, :with_basic_configuration_single_meter_and_tariffs,
                   fuel_type:,
                   reading_start_date:,
                   reading_end_date:,
                   reading: 0.0,
                   calendar: create(:calendar, calendar_type: :school))
          end

          it 'displays the no usage message' do
            expect(page).to have_text(I18n.t('advice_pages.no_usage.title'))
            expect(page).to have_text(reading_start_date.to_fs(:es_short))
          end
        end
      end

      context 'with very limited meter data' do
        let(:reading_start_date) { 1.day.ago }

        it 'displays not enough data message' do
          data_available_from = reading_start_date + 6.days
          expect(page).to have_text('Assuming we continue to regularly receive data we expect this analysis to be ' \
                                    "available after #{data_available_from.to_fs(:es_short)}")
        end

        it 'does not have other sections' do
          expect(page).to have_no_text(
            I18n.t("advice_pages.#{fuel_type}_out_of_hours.insights.your_out_of_hours_usage_title")
          )
          expect(page).to have_no_text(I18n.t("advice_pages.#{fuel_type}_out_of_hours.insights.comparison.title"))
        end
      end

      context 'with more than a week of meter data' do
        let(:reading_start_date) { 30.days.ago }

        it 'includes a summary of available data' do
          expect(page).to have_text("Since #{reading_start_date.to_fs(:es_short)}, 100&percnt; of your #{fuel_type} " \
                                    'was used when the school was closed')
        end

        it 'previews the comparison with other schools' do
          expect(page).to have_text(I18n.t("advice_pages.#{fuel_type}_out_of_hours.insights.comparison.title"))

          expect(page).to have_text('As we have less than a years worth of data for your school we are not yet able ' \
                                    "to benchmark your out of hours #{fuel_type} consumption against other schools.")

          well_managed = BenchmarkMetrics.const_get("BENCHMARK_OUT_OF_HOURS_USE_PERCENT_#{fuel_type.upcase}")

          expect(page).to have_text("In a year a well managed school will use less than #{(well_managed * 100).round}" \
                                    "&percnt; of its #{fuel_type} out of hours.")

          expect(page).to have_no_css("#comparison-#{fuel_type}-out-of-hours")
          expect(page).to have_no_link('Review our detailed analysis')
        end
      end

      context 'with more than a years meter data' do
        it 'includes a summary of whole year' do
          expect(page).to have_text(
            I18n.t("advice_pages.#{fuel_type}_out_of_hours.insights.your_out_of_hours_usage_title")
          )
          expect(page).to have_text("Over the last year 100&percnt; of your #{fuel_type} " \
                                    'was used when the school was closed')
        end

        it 'includes a comparison with other schools' do
          expect(page).to have_text(I18n.t("advice_pages.#{fuel_type}_out_of_hours.insights.comparison.title"))
          expect(page).to have_css("#comparison-#{fuel_type}-out-of-hours")
          expect(page).to have_link('Review our detailed analysis',
                                    href: polymorphic_path([:analysis, school, :advice, key], anchor: 'comparison'))
        end
      end
    end

    context "when on the 'Analysis' tab" do
      before { click_on 'Analysis' }

      it_behaves_like 'an out of hours advice page tab', tab: 'Analysis'

      it 'includes introduction' do
        expect(page).to have_text(I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.summary"))
      end

      context 'with very limited meter data' do
        let(:reading_start_date) { 1.day.ago }

        it 'displays not enough data message' do
          data_available_from = reading_start_date + 6.days
          expect(page).to have_text('Assuming we continue to regularly receive data we expect this analysis to be ' \
                                    "available after #{data_available_from.to_fs(:es_short)}")
        end
      end

      if gas_specific
        context 'with less than a month of data' do
          let(:reading_start_date) { 20.days.ago }

          it 'has by day section' do
            expect(page).to have_text(
              I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.usage_by_day_of_week.title")
            )
            expect(page).to have_css("#chart_wrapper_#{fuel_type}_by_day_of_week_tolerant")
            # not enough data for this
            expect(page).to have_no_css('#chart_wrapper_gas_heating_season_intraday_up_to_1_year')
          end
        end
      end

      context 'with less than a year of meter data' do
        let(:reading_start_date) { Date.new(2024, 1, 1) }
        let(:reading_end_date)   { Date.new(2024, 1, 31) }

        it 'has last year section' do
          expect(page).to have_text(I18n.t("advice_pages.#{fuel_type}_long_term.analysis.recent_trend.title"))
          expect(page).to have_no_text(
            I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.last_twelve_months.title")
          )
          expect(page).to have_css("#chart_wrapper_daytype_breakdown_#{fuel_type}_tolerant")
          expect(page).to have_css("##{fuel_type}-out-of-hours-table")
        end

        it 'has by day section' do
          expect(page).to have_text(
            I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.usage_by_day_of_week.title")
          )
          expect(page).to have_css("#chart_wrapper_#{fuel_type}_by_day_of_week_tolerant")
          if fuel_type == :gas
            # not enough data for this
            expect(page).to have_no_css('#chart_wrapper_gas_heating_season_intraday_up_to_1_year')
          end
        end

        if gas_specific
          # 8 weekend days, usage from factorybot is 0.5 kWh per half-hour. So 8 * 48 * 0.5 = 192 kWh
          it 'has potential savings figures in by day section' do
            expect(page).to have_text('By eliminating weekend gas consumption at your school you could save up to ' \
                                      '£19.20 (192kWh) per year.')
          end
        end

        it 'does not have a holiday usage section' do
          expect(page).to have_no_text(
            I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.holiday_usage.title")
          )
          expect(page).to have_no_css("#chart_wrapper_management_dashboard_group_by_week_#{fuel_type}")
          expect(page).to have_no_css('#holiday-usage-table')
        end

        context 'with holidays defined but none in period of meter data' do
          # create a number of holidays outside usage period
          let(:school) do
            create(:school, :with_basic_configuration_single_meter_and_tariffs,
                   fuel_type:,
                   reading_start_date:,
                   reading_end_date:,
                   calendar: create(:school_calendar, :with_terms_and_holidays,
                                    term_start_date: Date.new(2022, 1, 1)))
          end

          it 'does not have holiday usage section' do
            expect(page).to have_no_text(
              I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.holiday_usage.title")
            )
            expect(page).to have_no_css("#chart_wrapper_management_dashboard_group_by_week_#{fuel_type}")
            expect(page).to have_no_css('#holiday-usage-table')
          end
        end

        context 'with one holiday in period of meter data' do
          let(:school) do
            # create a number of holidays outside usage period
            calendar = create(:school_calendar, :with_terms_and_holidays, term_start_date: Date.new(2022, 1, 1))
            # ensure there's one holiday within the period to confirm table displays
            create(:calendar_event_holiday, calendar: calendar, start_date: Date.new(2024, 1, 6),
                                            end_date: Date.new(2024, 1, 13))
            create(:school, :with_basic_configuration_single_meter_and_tariffs,
                   fuel_type:,
                   reading_start_date:,
                   reading_end_date:,
                   calendar:)
          end

          it 'has holiday usage section' do
            travel_to reading_end_date do
              refresh
              expect(page).to have_text(
                I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.holiday_usage.title")
              )
              expect(page).to have_css("#chart_wrapper_management_dashboard_group_by_week_#{fuel_type}")
              expect(page).to have_css('#holiday-usage-table')
            end
          end
        end
      end

      context 'with more than a years meter data' do
        let(:reading_start_date) { 500.days.ago }

        it 'has last year section' do
          expect(page).to have_no_text(I18n.t("advice_pages.#{fuel_type}_long_term.analysis.recent_trend.title"))
          expect(page).to have_text(I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.last_twelve_months.title"))
          expect(page).to have_css("#chart_wrapper_daytype_breakdown_#{fuel_type}_tolerant")
          expect(page).to have_css("##{fuel_type}-out-of-hours-table")
        end

        it 'has by day section' do
          expect(page).to have_text(
            I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.usage_by_day_of_week.title")
          )
          expect(page).to have_css("#chart_wrapper_#{fuel_type}_by_day_of_week_tolerant")
        end

        it 'has a comparison with other schools section' do
          expect(page).to have_text(I18n.t('advice_pages.analysis.comparison.title'))
          expect(page).to have_css("#comparison-#{fuel_type}-out-of-hours")
          within "##{fuel_type}-out-of-hours-benchmark-comparison-table" do
            expect(page).to have_text('Your school')
            expect(page).to have_text('Well managed')
            expect(page).to have_text('% out of hours')
          end
        end

        context 'with holidays defined' do
          let(:school) do
            create(:school, :with_basic_configuration_single_meter_and_tariffs, fuel_type:, reading_start_date:)
          end

          it 'has a holiday usage section' do
            travel_to school.calendar.holidays.last.end_date do
              refresh
              expect(page).to have_text(
                I18n.t("advice_pages.#{fuel_type}_out_of_hours.analysis.holiday_usage.title")
              )
              expect(page).to have_css("#chart_wrapper_alert_group_by_week_#{fuel_type}_14_months")
              expect(page).to have_css('#holiday-usage-table')
            end
          end
        end
      end
    end

    context "when on the 'Learn More' tab" do
      before { click_on 'Learn More' }

      it_behaves_like 'an out of hours advice page tab', tab: 'Learn More'
    end
  end
end

describe 'out of hours advice page', :aggregate_failures do
  describe 'electricity' do
    let(:fuel_type) { :electricity }

    it_behaves_like 'an out of hours advice page'
  end

  describe 'gas' do
    let(:fuel_type) { :gas }

    it_behaves_like 'an out of hours advice page', gas_specific: true
  end
end
