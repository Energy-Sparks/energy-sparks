module Alerts::Usage # rubocop:todo Style/ClassAndModuleChildren
  class CommunitySchoolWeekComparisonGas < Alerts::Usage::SchoolWeekComparisonGas
    include AlertCommunityUseMixin
    def adjusted_temperature_comparison_chart
      :schoolweek_alert_2_week_comparison_for_internal_calculation_gas_adjusted_community_only
    end

    def unadjusted_temperature_comparison_chart
      :schoolweek_alert_2_week_comparison_for_internal_calculation_gas_unadjusted_community_only
    end
  end
end
