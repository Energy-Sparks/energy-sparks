# frozen_string_literal: true

module Solar
  class SolarEdgeLoaderJob < BaseSolarLoaderJob
    include GoodJob::ActiveJobExtensions::Concurrency

    # To reduce rate limiting issues, only allow a job to be processed at a time
    # These are enqueued manually and automatically during the consent process
    good_job_concurrency_rule(
      label: 'solar-edge-loader',
      apply_label: true,
      perform_limit: 1
    )

    private

    def upserter = Solar::SolarEdgeDownloadAndUpsert
    def solar_feed_type = 'Solar Edge'
  end
end
