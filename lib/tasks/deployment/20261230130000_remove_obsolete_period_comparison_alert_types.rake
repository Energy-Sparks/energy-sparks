# frozen_string_literal: true

namespace :after_party do
  desc 'Deployment task: remove_obsolete_period_comparison_alert_types'
  task remove_obsolete_period_comparison_alert_types: :environment do
    puts "Running deploy task 'remove_obsolete_period_comparison_alert_types'"

    # Dated period-comparison alerts removed from the codebase; drop their alert types.
    # (AlertType rows cascade to alerts, ratings, exclusions and errors.)
    obsolete_class_names = %w[
      AlertAutumnTerm20212022ElectricityComparison
      AlertAutumnTerm20212022GasComparison
      AlertAutumnTerm20212022StorageHeaterComparison
      AlertEaster2023ShutdownElectricityComparison
      AlertEaster2023ShutdownGasComparison
      AlertEaster2023ShutdownStorageHeaterComparison
      AlertHeatSaver2024ElectricityComparison
      AlertHeatSaver2024GasComparison
      AlertHeatSaver2024StorageHeaterComparison
      AlertJanAug20222023ElectricityComparison
      AlertJanAug20222023GasComparison
      AlertJanAug20222023StorageHeaterComparison
      AlertLayerUpPowerdownNovember2023ElectricityComparison
      AlertLayerUpPowerdownNovember2023GasComparison
      AlertLayerUpPowerdownNovember2023StorageHeaterComparison
      AlertLayerUpPowerdown11November2022ElectricityComparison
      AlertLayerUpPowerdown11November2022GasComparison
      AlertLayerUpPowerdown11November2022StorageHeaterComparison
      AlertSeptNov20212022ElectricityComparison
      AlertSeptNov20212022GasComparison
      AlertSeptNov20212022StorageHeaterComparison
    ]
    AlertType.where(class_name: obsolete_class_names).destroy_all

    # Update task as completed.  If you remove the line below, the task will
    # run with every deploy (or every time you call after_party:run).
    AfterParty::TaskRecord
      .create version: AfterParty::TaskRecorder.new(__FILE__).timestamp
  end
end
