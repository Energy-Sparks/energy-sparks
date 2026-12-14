# frozen_string_literal: true

require 'rails_helper'

describe 'activities index filter chevron hover' do
  def chevron_transform(target)
    selector = "#activities-hybrid-filters a[href='##{target}'] .activities-filter-chevron"
    page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).transform")
  end

  context 'with the activities index feature', with_feature: :activities_index do
    it 'turns a closed filter chevron to point up on hover', :js do
      visit activities_path(layout: 'hybrid')
      find("a[href='#activities-subject-collapse']").hover

      expect(chevron_transform('activities-subject-collapse')).to eq('matrix(-1, 0, 0, -1, 0, 0)')
    end

    it 'turns an open filter chevron to point down on hover', :js do
      visit activities_path(layout: 'hybrid')
      find("a[href='#activities-duration-collapse']").hover

      expect(chevron_transform('activities-duration-collapse')).to eq('matrix(1, 0, 0, 1, 0, 0)')
    end
  end
end
