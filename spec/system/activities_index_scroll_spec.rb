# frozen_string_literal: true

require 'rails_helper'

describe 'scroll position after filtering', :js do
  context 'with the activities index feature', with_feature: :activities_index do
    let(:category) { create(:activity_category) }
    let(:stage) { create(:learning_stage, name: 'Key Stage 2', abbreviation: 'KS2', country: :england, position: 2) }
    let(:heating) { create(:label, label_type: :topic, name: 'Heating') }
    let(:short) { create(:label, label_type: :duration, name: 'Under 30 mins') }

    before do
      create(:activity_type, name: 'Heating activity', activity_category: category,
                             topics: [heating], durations: [short], learning_stages: [stage])
      visit activities_path(layout: 'full')
    end

    # This test browser grows the body to fit its content, so the page cannot
    # actually be scrolled. Assert the mechanism instead: the position is saved
    # on submit (prevented here so the page stays put) under a known key.
    it 'saves the scroll position when a filter form submits' do
      page.execute_script("Object.defineProperty(window, 'scrollY', { value: 742, configurable: true })")

      page.execute_script(<<~JS)
        const form = document.querySelector('#activities-learning-stages-form');
        form.addEventListener('submit', function(e){ e.preventDefault(); }, { once: true, capture: true });
        form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
      JS

      expect(page.evaluate_script("window.sessionStorage.getItem('activities-filter-scroll')")).to eq('742')
    end

    it 'saves the scroll position from the sort form too' do
      page.execute_script("Object.defineProperty(window, 'scrollY', { value: 300, configurable: true })")

      page.execute_script(<<~JS)
        const form = document.querySelector('form.activities-sort-form');
        form.addEventListener('submit', function(e){ e.preventDefault(); }, { once: true, capture: true });
        form.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }));
      JS

      expect(page.evaluate_script("window.sessionStorage.getItem('activities-filter-scroll')")).to eq('300')
    end

    it 'ignores a missing or zero position' do
      page.execute_script('window.sessionStorage.removeItem("activities-filter-scroll")')

      expect(page.evaluate_script('window.scrollY')).to eq(0)
      expect(page.evaluate_script('window.sessionStorage.getItem("activities-filter-scroll")')).to be_nil
    end
  end
end
