# frozen_string_literal: true

require 'rails_helper'

describe 'Creating school meters', :meters do
  include ActiveJob::TestHelper
  include EmailHelpers

  let(:school) { create_active_school(name: 'Oldfield Park Infants', school_group: create(:school_group)) }

  shared_examples 'creating a meter' do |email: false, admin_fields: false|
    before do
      stub = instance_double(Meters::N3rgyMeteringService, status: :available,
                                                           available?: true,
                                                           consented?: true,
                                                           inventory: { device_id: 123_999 },
                                                           available_data: Time.zone.today..Time.zone.today,
                                                           type: :smets2)
      allow(Meters::N3rgyMeteringService).to receive(:new).and_return(stub)
      visit school_meters_path(school)
    end

    it 'requires a type' do
      click_on 'Create Meter'
      expect(page).to have_text("Meter type can't be blank")
    end

    it "#{admin_fields ? 'shows' : 'does not show'} admin-only fields", :aggregate_failures do
      [have_select('Data source'), have_select('Supplier'), have_select('Procurement route'),
       have_select('meter_admin_meter_statuses_id'), have_select('Meter system'), have_field('Manual reads?'),
       have_select('Gas unit'), have_select('DCC Smart Meter'), have_select('Perse API')].each do |matcher|
        if admin_fields
          expect(page).to matcher
        else
          expect(page).not_to matcher
        end
      end
    end

    context 'when filling in the form' do
      before do
        fill_in 'Meter Point Number', with: '123543'
        fill_in 'Name', with: 'Gas'
        fill_in 'Serial number', with: 'GAS-123'
        choose 'Gas'
        click_on 'Create Meter'
      end

      it 'allows adding of meters from the management page with validation' do
        expect(school.meters.pluck(:mpan_mprn)).to eq([123_543])
        expect(school.meters.first).to have_attributes(name: 'Gas', meter_serial_number: 'GAS-123', meter_type: 'gas')
        perform_enqueued_jobs
        if email
          expect(last_email).to have_attributes(subject: 'New smart meters found', to: [admin.email])
        else
          expect(ActionMailer::Base.deliveries.length).to eq(0)
        end
      end
    end
  end

  context 'when a school admin' do
    before { sign_in(create(:school_admin, school:)) }

    it_behaves_like 'creating a meter'
  end

  context 'when a group admin' do
    before { sign_in(create(:group_admin, school_group: school.school_group)) }

    it_behaves_like 'creating a meter'
  end

  context 'when an admin' do
    let(:admin) { create(:admin) }
    let(:data_source) { create(:data_source, name: 'Data Co') }

    before do
      data_source
      sign_in(admin)
    end

    it_behaves_like 'creating a meter', email: true, admin_fields: true

    context 'when all fields are filled in' do
      let(:supplier) { create(:supplier) }
      let(:procurement_route) { create(:procurement_route) }
      let(:meter_status) { create(:admin_meter_status) }

      before do
        supplier
        procurement_route
        meter_status
        visit school_meters_path(school)
        fill_in 'Meter Point Number', with: '123543'
        fill_in 'Name', with: 'Gas meter'
        fill_in 'Serial number', with: 'GAS-123'
        choose 'Gas'
        select 'HH', from: 'Meter system'
        select data_source.name, from: 'Data source'
        select supplier.name, from: 'Supplier'
        select procurement_route.organisation_name, from: 'Procurement route'
        select meter_status.label, from: 'meter_admin_meter_statuses_id'
        check 'Manual reads?'
        select 'Cubic Feet', from: 'Gas unit'
        select 'Smets2', from: 'DCC Smart Meter'
        select 'Half Hourly', from: 'Perse API'
        click_on 'Create Meter'
      end

      it 'saves all the submitted values' do
        expect(school.meters.find_by!(mpan_mprn: 123_543)).to have_attributes(
          name: 'Gas meter', meter_serial_number: 'GAS-123', meter_type: 'gas', meter_system: 'hh',
          data_source: data_source, supplier: supplier, procurement_route: procurement_route,
          admin_meter_status: meter_status, manual_reads: true, gas_unit: 'ft3', dcc_meter: 'smets2',
          perse_api: 'half_hourly'
        )
      end
    end
  end

  context 'with school group default suppliers', :js do
    let!(:electricity_supplier) { create(:supplier) }
    let!(:gas_supplier) { create(:supplier) }
    let!(:solar_supplier) { create(:supplier) }
    let(:group) do
      create(:school_group, default_supplier_electricity: electricity_supplier, default_supplier_gas: gas_supplier,
                            default_supplier_solar_pv: solar_supplier)
    end
    let(:school) { create(:school, school_group: group) }

    before do
      sign_in(create(:admin))
      visit school_meters_path(school)
    end

    it 'selects the default for the meter type', :aggregate_failures do
      expect(page).to have_select('Supplier', selected: '')
      choose 'Electricity'
      expect(page).to have_select('Supplier', selected: electricity_supplier.name)
      choose 'Gas'
      expect(page).to have_select('Supplier', selected: gas_supplier.name)
      choose 'Solar pv', exact: true
      expect(page).to have_select('Supplier', selected: solar_supplier.name)
      choose 'Exported solar pv'
      expect(page).to have_select('Supplier', selected: solar_supplier.name)
      fill_in 'Meter Point Number', with: '1234567890123'
      click_on 'Create Meter'
      expect(page).to have_link('1234567890123')
      expect(school.meters.last).to have_attributes(mpan_mprn: 1_234_567_890_123, supplier: solar_supplier)
    end
  end
end
