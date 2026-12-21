# == Schema Information
#
# Table name: issues
#
#  id             :bigint(8)        not null, primary key
#  fuel_type      :integer
#  issue_type     :integer          default("issue"), not null
#  issueable_type :string
#  pinned         :boolean          default(FALSE)
#  review_date    :date
#  status         :integer          default("open"), not null
#  title          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  created_by_id  :bigint(8)
#  issueable_id   :bigint(8)
#  owned_by_id    :bigint(8)
#  updated_by_id  :bigint(8)
#
# Indexes
#
#  index_issues_on_created_by_id                    (created_by_id)
#  index_issues_on_issueable_type_and_issueable_id  (issueable_type,issueable_id)
#  index_issues_on_owned_by_id                      (owned_by_id)
#  index_issues_on_updated_by_id                    (updated_by_id)
#
# Foreign Keys
#
#  fk_rails_...  (created_by_id => users.id)
#  fk_rails_...  (owned_by_id => users.id)
#  fk_rails_...  (updated_by_id => users.id)
#
class Issue < ApplicationRecord
  include CsvExportable

  delegated_type :issueable, types: %w[School SchoolGroup DataSource Supplier SchoolOnboarding]
  delegate :name, to: :issueable

  belongs_to :school_group, lambda {
    where(issues: { issueable_type: 'SchoolGroup' })
  }, foreign_key: 'issueable_id', optional: true
  belongs_to :school, -> { where(issues: { issueable_type: 'School' }) }, foreign_key: 'issueable_id', optional: true

  belongs_to :created_by, class_name: 'User'
  belongs_to :updated_by, class_name: 'User'
  belongs_to :owned_by, class_name: 'User', optional: true

  has_many :issue_meters, dependent: :destroy
  has_many :meters, through: :issue_meters

  has_and_belongs_to_many :issue_tags, inverse_of: :issues # rubocop:disable Rails/HasAndBelongsToMany

  scope :for_school_group, lambda { |school_group|
    where(issues: { issueable_type: 'SchoolGroup', issueable_id: school_group }).or(
      where(issues: { issueable_type: 'School', issueable_id: school_group.assigned_schools })
    )
  }

  # Exclude issues from inactive (archived schools in this case)
  # (Issues are already removed when a school is marked as deleted)
  scope :active, lambda {
    joins("LEFT JOIN schools ON schools.id = issues.issueable_id AND issues.issueable_type = 'School'")
      .where("issues.issueable_type != 'School' OR schools.active = ?", true)
  }

  scope :for_issue_types, ->(issue_types) { where(issue_type: issue_types) }
  scope :for_owned_by, ->(owned_by) { where(owned_by:) }
  scope :for_statuses, ->(statuses) { where(status: statuses) }
  scope :for_issue_tag, lambda { |issue_tag|
    joins(:issue_tags).where(issue_tags: { id: issue_tag })
  }
  scope :exclude_issue_tag, lambda { |issue_tag|
    where.not(id: joins(:issue_tags).where(issue_tags: { id: issue_tag }))
  }
  scope :search, lambda { |search|
    joins(:rich_text_description).where('title ~* ? or action_text_rich_texts.body ~* ?', search, search)
  }

  scope :for_issueable, ->(issueable = nil) { issueable ? where(issueable: issueable) : all }

  scope :with_owner, -> { where.not(owned_by_id: nil) }

  scope :by_pinned, -> { order(pinned: :desc) }
  scope :by_review_date, -> { order(review_date: :asc) }
  scope :by_status, -> { order(status: :asc) }
  scope :by_updated_at, -> { order(updated_at: :desc) }
  scope :by_created_at, -> { order(created_at: :desc) }

  scope :by_priority_order, -> { by_review_date.by_pinned.by_status.by_updated_at }
  scope :admin_meter_issues, lambda { |admin|
    joins(meters: { school: :school_group }).where('school_group.default_issues_admin_user': admin)
                                            .where('issues.owned_by_id IS NULL OR issues.owned_by_id != ?', admin.id)
                                            .distinct
  }

  has_rich_text :description
  enum :issue_type, { issue: 0, note: 1 }, default: :issue
  enum :fuel_type, { electricity: 0, gas: 1, solar: 2, gas_and_electricity: 3, alternative_heating: 4 }
  enum :status, { open: 0, closed: 1 }, prefix: true, default: :open

  validates :issue_type, :status, :title, :description, presence: true

  before_save :remove_review_date, if: -> { status_changed?(to: 'closed') }

  def resolve!(attrs = {})
    self.attributes = attrs
    remove_review_date
    status_closed!
  end

  def school_archived?
    issueable.is_a?(School) && issueable.archived?
  end

  def archived?
    status_open? && school_archived?
  end

  def resolvable?
    status_open? && !school_archived?
  end

  def self.csv_headers
    ['For', 'Name', 'Title', 'Description', 'Fuel type', 'Type', 'Status', 'Status summary', 'Tags', 'Meters',
     'Meter status', 'Data sources', 'Owned by', 'Next review date', 'Created by', 'Created at', 'Updated by',
     'Updated at']
  end

  def self.csv_attributes
    %w[issueable_type.titleize issueable.name title description.to_plain_text fuel_type issue_type status
       status_summary issue_tag_labels mpan_mprns admin_meter_statuses data_source_names owned_by.display_name
       review_date created_by.display_name created_at updated_by.display_name updated_at]
  end

  def self.issue_type_images
    { issue: 'exclamation-circle', note: 'sticky-note' }
  end

  def self.issue_type_classes
    { issue: 'danger', note: 'warning' }
  end

  def self.status_classes
    { open: 'info', closed: 'secondary' }
  end

  def status_summary
    "#{status} #{issue_type}"
  end

  def issue_type_image
    self.class.issue_type_image(issue_type)
  end

  def self.issue_type_image(issue_type)
    issue_type_images[issue_type.to_sym]
  end

  def mpan_mprns
    ordered_meters.filter_map(&:mpan_mprn).join('|').presence
  end

  def issue_tag_labels
    issue_tags.pluck(:label).join('|').presence
  end

  def admin_meter_statuses
    labels = ordered_meters.map { |meter| meter.admin_meter_status&.label }
    return nil if labels.compact.empty?
    return labels.first if labels.uniq.size == 1

    labels.map { |label| label || 'None' }.join('|')
  end

  def data_source_names
    ordered_meters.filter_map { |meter| meter.data_source.try(:name) }.uniq.join('|').presence
  end

  def school_group
    issueable.is_a?(SchoolGroup) ? issueable : issueable.try(:school_group)
  end

  private

  def ordered_meters = meters.sort_by(&:mpan_mprn)

  def remove_review_date
    self.review_date = nil
  end
end
