# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Adding a new school group', :include_application_helper, :school_groups do
  let!(:admin) { create(:admin) }

  before do
    sign_in(admin)
    visit root_path
    click_on 'Manage'
    click_on 'Admin'
  end

  context 'with diocese' do
    before { click_on 'Manage School Groups' }

    it { expect(page).to have_no_link("New #{I18n.t('school_groups.clusters.group_type.diocese')} group") }
  end

  context 'with local authority group' do
    before { click_on 'Manage School Groups' }

    it {
      expect(page).to have_no_link("New #{I18n.t('school_groups.clusters.group_type.local_authority_area')} group")
    }
  end

  context 'when using the menu' do
    before do
      click_on 'Manage School Groups'
      click_on 'New school group'
    end

    it { expect(page).to have_current_path(new_admin_school_group_path) }
  end

  context 'when creating an organisation group' do
    let(:scoreboard) { create(:scoreboard, name: 'BANES and Frome') }
    let(:dark_sky_weather_area) { create(:dark_sky_area, title: 'BANES dark sky weather') }

    before do
      scoreboard
      dark_sky_weather_area
      visit new_admin_school_group_path
    end

    it { expect(page).to have_text('New School group') }
    it { expect(page).to have_css('#group-defaults') }

    context 'when required data has not been entered' do
      before { click_on 'Create School group' }

      it { expect(page).to have_text('New School group') }
      it { expect(page).to have_text("Name can't be blank") }
    end

    context 'when required data have been entered' do
      before do
        fill_in 'Name', with: 'A group'
      end

      def default_attributes(attributes)
        attributes.select { |key, _value| key.to_s.start_with?('default_') }.compact.symbolize_keys
      end

      it 'creates the group with the expected defaults', :aggregate_failures do
        click_on 'Create School group'
        attributes = { name: 'A group', description: '', group_type: 'multi_academy_trust', public: true,
                       default_template_calendar: nil, default_dark_sky_area: nil, default_weather_station: nil,
                       default_scoreboard: nil, default_issues_admin_user: nil, default_country: 'england',
                       default_chart_preference: 'default' }
        group = SchoolGroup.last
        expect(group).to have_attributes(attributes)
        expect(default_attributes(group.attributes).compact).to match_array(default_attributes(attributes))
      end
    end

    context 'when all data has been entered' do
      let(:calendar) { create(:calendar, calendar_type: :regional, title: 'BANES calendar') }
      let(:weather_station) { create(:weather_station) }
      let(:fuels) { { electricity: 'Electricity', gas: 'Gas', solar_pv: 'Solar PV' } }
      let(:meter_defaults) do
        fuels.transform_values do
          { status: create(:admin_meter_status), data_source: create(:data_source),
            procurement_route: create(:procurement_route), supplier: create(:supplier) }
        end
      end
      let(:group) { SchoolGroup.find_by!(name: 'BANES') }

      before do
        calendar
        weather_station
        meter_defaults
        visit new_admin_school_group_path

        fill_in 'Name', with: 'BANES'
        fill_in 'Description', with: 'Bath & North East Somerset'
        select 'Local authority', from: 'Group type'
        uncheck 'Public'
        select calendar.title, from: 'Default Template Calendar'
        select scoreboard.name, from: 'Default scoreboard'
        select dark_sky_weather_area.title, from: 'Default Dark Sky Weather Data Feed Area'
        select weather_station.title, from: 'Default Weather Station'
        select 'Admin', from: 'Default issues admin user'
        select 'Wales', from: 'Default country'
        choose 'Display chart data in kwh, where available'
        fuels.each do |fuel, label|
          defaults = meter_defaults.fetch(fuel)
          select defaults[:status].label, from: "Default admin meter status for #{label}"
          select defaults[:data_source].name, from: "Default data source for #{label}"
          select defaults[:procurement_route].organisation_name, from: "Default procurement route for #{label}"
          select defaults[:supplier].name, from: "Default supplier for #{label}"
        end
        click_on 'Create School group'
      end

      it 'saves all the submitted group fields', :aggregate_failures do
        expect(group).to have_attributes(
          description: 'Bath & North East Somerset', group_type: 'local_authority', public: false,
          default_template_calendar: calendar, default_scoreboard: scoreboard,
          default_dark_sky_area: dark_sky_weather_area, default_weather_station: weather_station,
          default_issues_admin_user: admin, default_country: 'wales', default_chart_preference: 'usage',
          **meter_defaults.flat_map do |fuel, defaults|
            [["admin_meter_status_#{fuel}", defaults[:status]],
             ["default_data_source_#{fuel}", defaults[:data_source]],
             ["default_procurement_route_#{fuel}", defaults[:procurement_route]],
             ["default_supplier_#{fuel}", defaults[:supplier]]]
          end.to_h
        )
      end
    end
  end

  context 'when creating a project group' do
    before do
      click_on 'Manage Project Groups'
      click_on 'New Project group'
    end

    it { expect(page).to have_text('New Project group') }
    it { expect(page).to have_no_css('#group-defaults') }

    context 'when required data has not been entered' do
      before { click_on 'Create School group' }

      it { expect(page).to have_text('New Project group') }
      it { expect(page).to have_text("Name can't be blank") }
    end

    context 'when all data has been entered' do
      before do
        fill_in 'Name', with: 'Project'
        fill_in 'Description', with: 'Project description'
        click_on 'Create School group'
      end

      it 'is created' do
        expect(SchoolGroup.where(name: 'Project').count).to eq(1)
      end

      it { expect(SchoolGroup.where(name: 'Project').first.project?).to be(true) }
      it { expect(SchoolGroup.where(name: 'Project').first.default_issues_admin_user).to be_nil }
    end
  end
end
