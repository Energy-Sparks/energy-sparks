# frozen_string_literal: true

require 'rails_helper'

describe 'activities index explore filters' do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let(:transport) { create(:label, label_type: :topic, name: 'Transport') }
    let(:aim) { create(:label, label_type: :aim, name: 'Reduce electricity baseload') }
    let(:short) { create(:label, label_type: :duration, name: 'Under 30 mins') }
    let(:long) { create(:label, label_type: :duration, name: 'Over 1 hr') }
    let(:science) { create(:subject_area, name: 'Science', country: :england) }
    let(:geography) { create(:subject_area, name: 'Geography', country: :england) }
    let(:welsh_subject) { create(:subject_area, name: 'Humanities', country: :wales) }

    # No JavaScript in these specs, so tick the control then submit its form
    let(:choose_then_apply) do
      lambda do |label, form_selector|
        within(form_selector) do
          choose label
          find('input[type=submit]').click
        end
      end
    end

    let(:check_then_apply) do
      lambda do |label, form_selector|
        within(form_selector) do
          check label
          find('input[type=submit]').click
        end
      end
    end

    before do
      category = create(:activity_category)

      create(:activity_type, name: 'Heating short science', activity_category: category,
                             topics: [heating], durations: [short], subject_areas: [science])
      create(:activity_type, name: 'Transport long geography', activity_category: category,
                             topics: [transport], durations: [long], subject_areas: [geography])
      create(:activity_type, name: 'Aim only activity', activity_category: category,
                             aims: [aim], durations: [short], subject_areas: [science])
      visit activities_path(layout: 'full')
    end

    it 'shows the topic list by default' do
      expect(page).to have_css('.form-check', text: 'Heating')
      expect(page).to have_css('.form-check', text: 'Transport')
      expect(page).to have_no_css('.form-check', text: aim.name)
    end

    it 'shows duration and subject lists' do
      expect(page).to have_css('.form-check', text: 'Under 30 mins')
      expect(page).to have_css('.form-check', text: 'Science')
    end

    it 'does not offer an all-topics option' do
      expect(page).to have_css('#activities-view-by-options', text: 'Heating')
      expect(page).to have_no_css('#activities-view-by-options', text: 'All topics')
    end

    it 'offers only subjects for the selected country' do
      expect(page).to have_css('.form-check', text: 'Science')
      expect(page).to have_no_css('.form-check', text: 'Humanities')
    end

    context 'when switching to aim' do
      before { choose_then_apply.call('Aim', '#activities-view-by-form') }

      it 'shows the aim list instead of topics' do
        expect(page).to have_css('.form-check', text: aim.name)
        expect(page).to have_no_css('.form-check', text: 'Heating')
      end

      it 'does not offer an all-aims option' do
        expect(page).to have_no_css('#activities-view-by-options', text: 'All aims')
      end
    end

    context 'when a topic is chosen' do
      before { choose_then_apply.call('Heating', '#activities-label-form') }

      it 'filters the list' do
        expect(page).to have_text('Heating short science')
        expect(page).to have_no_text('Transport long geography')
      end

      it 'shows a removable chip for the topic' do
        expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
        expect(page).to have_css('#activities-selected-filters .btn .fa-xmark')
      end

      it 'marks the option as pressed' do
        expect(page).to have_checked_field('Heating')
      end

      it 'removes the topic when the chip is clicked' do
        find('#activities-selected-filters .btn', text: 'Heating').click

        expect(page).to have_text('Transport long geography')
        expect(page).to have_no_checked_field('Heating')
      end
    end

    context 'when a topic and a duration are chosen' do
      before do
        choose_then_apply.call('Heating', '#activities-label-form')
        check_then_apply.call('Under 30 mins', '#activities-duration-form')
      end

      it 'applies both filters' do
        expect(page).to have_text('Heating short science')
        expect(page).to have_no_text('Transport long geography')
        expect(page).to have_no_text('Aim only activity')
      end

      it 'shows a chip for each' do
        expect(page).to have_css('#activities-selected-filters .btn', text: 'Heating')
        expect(page).to have_css('#activities-selected-filters .btn', text: 'Under 30 mins')
      end

      it 'clears everything with clear all' do
        click_on 'Clear all'

        expect(page).to have_text('Transport long geography')
        expect(page).to have_no_checked_field('Heating')
      end
    end

    context 'when the same duration is clicked twice' do
      before do
        check_then_apply.call('Under 30 mins', '#activities-duration-form')
        find_by_id('activities-duration-form').tap do |form|
          form.uncheck('Under 30 mins')
          form.find('input[type=submit]').click
        end
      end

      it 'clears the duration filter' do
        expect(page).to have_text('Transport long geography')
        expect(page).to have_no_checked_field('Under 30 mins')
      end
    end

    context 'with an aim selected and the list switched' do
      before do
        choose_then_apply.call('Aim', '#activities-view-by-form')
        choose_then_apply.call(aim.name, '#activities-label-form')
        choose_then_apply.call('Topic', '#activities-view-by-form')
      end

      it 'drops the aim so it cannot filter invisibly' do
        expect(page).to have_no_css('#activities-selected-filters .btn', text: aim.name)
        expect(page).to have_text('Transport long geography')
      end
    end

    context 'when the task type is an action' do
      before do
        within('#activities-task-type-form') do
          find('label.forms-filter-button', text: 'School actions').click
          find('input[type=submit]').click
        end
      end

      it 'offers focus instead of the activity filters' do
        expect(page).to have_css('#activities-explore-filters', text: 'I want to focus on…')
        expect(page).to have_no_css('.form-check', text: 'Heating')
        expect(page).to have_no_text('Refine results')
      end

      it 'does not offer an any-focus option' do
        lighting = create(:label, label_type: :focus, name: 'Lighting')
        create(:intervention_type, name: 'LED lighting swap', focuses: [lighting])

        visit activities_path(layout: 'full', task_type: 'action')

        expect(page).to have_css('#activities-view-by-options', text: 'Lighting')
        expect(page).to have_no_css('#activities-view-by-options', text: 'Any focus')
      end
    end
  end
end
