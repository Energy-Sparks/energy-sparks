module Alerts::Usage # rubocop:todo Style/ClassAndModuleChildren
  class CommunitySchoolWeekComparisonElectricity < Alerts::Usage::SchoolWeekComparisonElectricity
    include AlertCommunityUseMixin
  end
end
