# frozen_string_literal: true

require 'rails_helper'

describe 'Editing school groups', :school_groups do
  let(:admin) { create(:admin, name: 'admin_user') }

  before { sign_in(admin) }

  describe 'editing a project group' do
    let!(:school_group) { create(:school_group, group_type: :project) }

    before do
      visit admin_school_group_path(school_group)
      click_on 'Edit'
      fill_in 'Name', with: 'New name'
      uncheck 'Public'
      select 'admin_user', from: 'Admin user'
      click_on 'Update School group'
      school_group.reload
    end

    it { expect(school_group.name).to eq('New name') }
    it { expect(school_group).not_to be_public }
    it { expect(school_group.default_issues_admin_user_id).to eq(admin.id) }
  end

  describe 'editing a diocese group' do
    let!(:school_group) { create(:school_group, group_type: :diocese) }

    before do
      visit admin_school_group_path(school_group)
      click_on 'Edit'
      fill_in 'Name', with: 'New name'
      uncheck 'Public'
      click_on 'Update School group'
      school_group.reload
    end

    it { expect(school_group.name).to eq('New name') }
    it { expect(school_group).not_to be_public }
  end

  describe 'editing an organisation group' do
    let(:fuels) { { electricity: 'Electricity', gas: 'Gas', solar_pv: 'Solar PV' } }
    let(:school_group) { create(:school_group, **school_group_attributes) }
    let(:new_attributes) do
      school_group_attributes(calendar_title: 'New calendar').merge(
        name: 'New Name', description: 'new description', group_type: 'local_authority', public: false,
        default_country: 'wales', default_chart_preference: 'usage', default_issues_admin_user: admin
      )
    end

    def school_group_attributes(calendar_title: 'A calendar')
      defaults = fuels.transform_values do
        { status: create(:admin_meter_status), data_source: create(:data_source),
          procurement_route: create(:procurement_route), supplier: create(:supplier) }
      end
      { name: 'A Group', description: 'Original description', group_type: :multi_academy_trust,
        invoiced_as: 'Group plc',
        public: true, default_template_calendar: create(:calendar, calendar_type: :regional, title: calendar_title),
        default_dark_sky_area: create(:dark_sky_area),
        default_weather_station: create(:weather_station),
        default_scoreboard: create(:scoreboard), default_country: :england,
        default_chart_preference: :carbon, default_issues_admin_user: create(:admin),
        **fuel_attributes(defaults) }
    end

    def fuel_attributes(defaults_by_fuel)
      defaults_by_fuel.flat_map do |fuel, defaults|
        [["admin_meter_status_#{fuel}", defaults[:status]],
         ["default_data_source_#{fuel}", defaults[:data_source]],
         ["default_procurement_route_#{fuel}", defaults[:procurement_route]],
         ["default_supplier_#{fuel}", defaults[:supplier]]]
      end.to_h
    end

    before do
      school_group
      new_attributes
      visit edit_admin_school_group_path(school_group)
    end

    # rubocop:disable-next RSpec/ExampleLength -- Verify all fields on the same form.
    it 'shows the saved values', :aggregate_failures do
      expect(page).to have_field('Name', with: school_group.name)
      expect(page).to have_field('Description', with: school_group.description)
      expect(page).to have_field('Invoiced as', with: school_group.invoiced_as)
      expect(page).to have_select('Group type', selected: school_group.group_type.humanize.capitalize)
      expect(page).to have_field('Public', checked: school_group.public?)
      expect(page).to have_select('Default Template Calendar', selected: school_group.default_template_calendar.title)
      expect(page).to have_select('Default Dark Sky Weather Data Feed Area',
                                  selected: school_group.default_dark_sky_area.title)
      expect(page).to have_select('Default Weather Station', selected: school_group.default_weather_station.title)
      expect(page).to have_select('Default scoreboard', selected: school_group.default_scoreboard.name)
      expect(page).to have_select('Default country', selected: school_group.default_country.titleize)
      chart_preference = I18n.t(school_group.default_chart_preference,
                                scope: 'school_groups.chart_updates.index.default_chart_preference')
      expect(page).to have_checked_field(chart_preference)
      expect(page).to have_select('Admin user',
                                  selected: school_group.default_issues_admin_user.display_name)
      fuels.each do |fuel, label|
        expect(page).to have_select("Default admin meter status for #{label}",
                                    selected: school_group.public_send("admin_meter_status_#{fuel}").label)
        expect(page).to have_select("Default data source for #{label}",
                                    selected: school_group.public_send("default_data_source_#{fuel}").name)
        procurement_route = school_group.public_send("default_procurement_route_#{fuel}")
        expect(page).to have_select("Default procurement route for #{label}",
                                    selected: procurement_route.organisation_name)
        expect(page).to have_select("Default supplier for #{label}",
                                    selected: school_group.public_send("default_supplier_#{fuel}").name)
      end
    end

    # rubocop:disable-next RSpec/ExampleLength -- Verify all changes in one submission.
    it 'saves changes to all inputs without updating existing meters', :aggregate_failures do
      school = create(:school, school_group: school_group)
      original_supplier = school_group.default_supplier_electricity
      meter = create(:electricity_meter, school: school, supplier: original_supplier)

      fill_in 'Name', with: new_attributes[:name]
      fill_in 'Description', with: new_attributes[:description]
      fill_in 'Invoiced as', with: new_attributes[:invoiced_as]
      select new_attributes[:group_type].humanize.capitalize, from: 'Group type'
      uncheck 'Public'
      select new_attributes[:default_template_calendar].title, from: 'Default Template Calendar'
      select new_attributes[:default_dark_sky_area].title, from: 'Default Dark Sky Weather Data Feed Area'
      select new_attributes[:default_weather_station].title, from: 'Default Weather Station'
      select new_attributes[:default_scoreboard].name, from: 'Default scoreboard'
      select new_attributes[:default_country].titleize, from: 'Default country'
      choose I18n.t(new_attributes[:default_chart_preference],
                    scope: 'school_groups.chart_updates.index.default_chart_preference')
      select new_attributes[:default_issues_admin_user].display_name, from: 'Admin user'
      fuels.each do |fuel, label|
        select new_attributes.fetch("admin_meter_status_#{fuel}").label, from: "Default admin meter status for #{label}"
        select new_attributes.fetch("default_data_source_#{fuel}").name, from: "Default data source for #{label}"
        route = new_attributes.fetch("default_procurement_route_#{fuel}")
        select route.organisation_name, from: "Default procurement route for #{label}"
        select new_attributes.fetch("default_supplier_#{fuel}").name, from: "Default supplier for #{label}"
      end
      click_on 'Update School group'
      expect(school_group.reload).to have_attributes(new_attributes)
      expect(meter.reload.supplier).to eq(original_supplier)
    end

    it 'allows a supplier default to be cleared' do
      electricity_supplier = school_group.default_supplier_electricity
      gas_supplier = school_group.default_supplier_gas
      select '', from: 'Default supplier for Solar PV'
      click_on 'Update School group'

      expect(school_group.reload).to have_attributes(default_supplier_solar_pv: nil,
                                                     default_supplier_electricity: electricity_supplier,
                                                     default_supplier_gas: gas_supplier)
    end
  end
end
