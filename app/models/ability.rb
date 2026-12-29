# frozen_string_literal: true

# CANCAN DEFAULTS
#
# CanCan has some default aliases and matchers:
#
# :all matches any object
# :manage matches any action
# :read is an alias for [:index, :show]
#
# CUSTOM ALIASES
#
# We alias :create, :read, :update, :destroy to :crud
#
# CUSTOM OBJECTS
#
# We use some symbols to refer to things which don't otherwise have a model to refer to.
# These are generally used for admin specific functionality and generally with just :manage or
# :show as an action
#
# :admin_functions - Admin specific pages
# :all_schools - All schools on site, include those that arenot visible
# :funders - all funders
# :geocoding - Geocoding/location objects on school details form
# :parent_calendars - Parent calendars
# :read_invisible_schools - whether to show invisible schools on school index page. Admin only
#
# CUSTOM CONTROLLER ACTIONS
#
# When we call `load_and_authorize_resource` in a controller CanCan will check whether the user can access
# the controller action before it is called. This includes not only the CRUD methods but also any custom
# method.
#
# So, for example, in order for any user to be able to access the ActivityType search page we need to grant:
#
# ```
# can :search, ActivityType
# ```
#
# So some of the actions given below actually map to controller actions. But others are custom actions used in
# specific parts of the code, usually in controllers or templates to manage access to other fine-grained functionality
#
# CUSTOM ABILITIES
#
# The default set of CRUD actions defined for Active Record models is not fine-grained enough to cover our use cases.
# E.g. some users may be able to edit some details of a school, but not its full configuration.
#
# In other cases we provide additional reports or views of information about a School or SchoolGroup which are not tied
# to a specific model, e.g. being able to view the onboarding status of a set of schools. Or a summary of their metering
# setup and data.
#
# In both of these cases we will create and use custom abilities to allow these to be granted to different roles
#
# Where these features are tied to specific controller actions, then the ability will be named after the action. Otherwise
# we should use a clear, describable name
#
#
# CARE OVER USE OF :manage
#
# The +:manage+ alias covers all CRUD actions AND all custom abilities. We should avoid granting +:manage+ access to
# models as it can lead to granting permissions that a user shouldn't have.
#
# This means listing out all the abilities for a model and role in this file, but this is ultimately much clearer
# to debug and test.
#
# There is still some retrospective tidying up to do around use of +:manage+
#
# SCHOOLS AND GROUP CUSTOM ABILITIES
#
# :change_data_enabled - can enable/disable data enabled features for a school. Admin only
# :change_data_processing - can enabled/disable data processing. Admin only
# :change_public - can make school public or private. Admin only
# :change_visibility - can change visibility of school. Admin only
# :configure - can update configuration for a school. Admin only
# :download_school_data - can download school meter and related data
# :expert_analyse - can access internal 'expert analysis' pages. Admin only
# :manage_users - can manage users
# :manage_solar_feed_configuration - can manage solar data feeds. Admin only
# :manage_school_times - can manage school open/close times
# :my_school_menu - can see 'my school' menu when logged in
# :read_dashboard_menu - can see pupil/adult dashboard buttons on school pages.
# :read_restricted_advice - can access tariff/costs pages.
# :read_restricted_analysis - can access restricted analysis (costs). Obsolete?
# :regenerate_school_data - can access functionality to regenerate a school. Admin only
# :remove_school - can remove/archive a School. Admin only
#
# :show_management_dash - whether to show prompts and messages on dashboard (see Promptable), whether to
# show print view, plus whether to show other data enabled features on school dashboards. Access to dashboard itself is
# covered by :show
#
# :show_pupils_dash - can view pupil dashboard link. Adult dashboard just uses :show
# :start_programme - can start a programme for a school.
# :validate_meters - can validate meter data for a school. Admin only
# :view_advice_pages - can access old analysis pages. Admin only
# :view_content_reports - can view admin only reports from overnight jobs
# :view_dcc_data - can view DCC debug detail for school meters. Admin only
# :view_target_data - can see debug for targets feature. Admin only
#
# SCHOOL GROUP ACTIONS
#
# :compare - can compare schools in this group. Used to add/remove links to compare functionality
# :manage_settings - see manage group menu
# access to viewing clusters on school group dashboard. Used to control access to SECR report page too
#
# METERS
#
# :grant_consent - can grant consent for a meter. Admin only
# :report_on - can view data report for a Meter. Admin only
# :view_inventory - can view DCC meter inventory. Admin only
# :view_meter_attributes - can view meter attributes for a Meter. Admin only
# :view_tariff_reports - can view summary of tariffs for a meter. Admin only
# :withdraw_consent - can withdrawn consent for a meter. Admin only
#
# Other objects and functionality is covered by the CanCan default operations, e.g. CRUD, show, index, manage
class Ability
  include CanCan::Ability

  def initialize(user)
    user ||= User.new # guest user (not logged in)
    alias_action :create, :read, :update, :destroy, to: :crud

    common_permissions(user)

    if user.guest?
      guest_permissions(user)
    elsif user.school_onboarding?
      onboarding_permissions(user)
    elsif user.admin? || user.analytics?
      super_user_permissions(user)
    elsif user.pupil?
      pupil_permissions(user)
    elsif user.student?
      student_permissions(user)
    elsif user.staff?
      staff_permissions(user)
    elsif user.school_admin?
      school_admin_permissions(user)
    elsif user.group_manager?
      group_manager_permissions(user)
    elsif user.group_admin?
      group_admin_permissions(user)
    end
  end

  # All users can do these things, even if not logged in
  def common_permissions(user)
    can %i[read recommended], [ActivityCategory, InterventionTypeGroup]
    can %i[read search for_school], [ActivityType, InterventionType]
    can :read, ProgrammeType

    # Anyone can view published content
    can :show, Cms::Category, published: true
    can :show, Cms::Page, published: true

    can :index, School
    # Anyone can view any visible school whose data sharing is set to public
    can %i[show show_pupils_dash], School, visible: true, data_sharing: :public

    can :read, Scoreboard, public: true

    # Allow anyone to see public school group. The actual schools that are shown
    # are filtered using based on whether user can :show the school
    can :show, SchoolGroup, public: true

    # TODO: do we need both index and show here, or just show?
    can :read, Activity, school: { visible: true }
    can :read, [FindOutMore, Observation, TransportSurvey, SchoolTarget]
    can :read, Location

    can :live_data, Cad, visible: true, public: true

    cannot :debug_metadata, :all

    # Used to limit access to content contributed by student/pupil users
    # Content posted by adult users, or where user is not known (legacy content) is visible to all
    # Otherwise pupil content only visible to users in same school or group
    can :view_contributed_content, [Activity, Observation] do |content|
      contributors = [content.created_by, content.updated_by].compact
      any_student  = contributors.any?(&:student_user?)

      user_school = user&.school
      user_group  = user&.school_group || user_school&.school_group

      content_school = content&.school
      content_group  = content_school&.school_group

      same_school = content_school && user_school && content_school == user_school
      same_group  = content_group && user_group && content_group == user_group

      # Allow if no student contributors; otherwise restrict to same school or same group
      !any_student || same_school || same_group
    end
  end

  # Users who are not yet signed in, or registered can begin onboarding
  def guest_permissions(user)
    return unless user.guest?
    can :manage, SchoolOnboarding, created_user_id: nil
  end

  def onboarding_permissions(user)
    return unless user.school_onboarding?

    # Users who are still onboarding can manage their in-progress SchoolOnboarding
    can :manage, SchoolOnboarding do |onboarding|
      onboarding.created_user == user || onboarding.created_user.nil?
    end
  end

  # These are permissions granted to all logged in users, except pupils
  def registered_user_permissions(user)
    return if user.pupil?

    can :manage, User, id: user.id
    can :enable_alerts, User, id: user.id
    can :manage, Contact, user_id: user.id
  end

  # These are permissions for school users (staff and pupils)
  def school_user_common_permissions(user, school_scope = { id: user.school_id, visible: true })
    return unless user.student_user? || user.staff?

    can :manage, Location, school_id: user.school_id

    can %i[show show_pupils_dash show_management_dash], School, school_scope
    # Extend default permission to see visible schools with public data to also add permission to
    # view visible schools in the same group that have data sharing set to be 'within_group'
    can %i[show show_pupils_dash], School,
        data_sharing: :within_group, school_group_id: user.school.school_group_id, visible: true

    can :show, SchoolGroup, id: user.school.school_group_id
    can :show_management_dash, SchoolGroup, id: user.school.school_group_id

    can %i[show read index], Audit, school: school_scope
    can :manage, [Activity, Observation], school: school_scope
    can :read, Scoreboard, public: false, id: user.default_scoreboard.try(:id)
    can :read, :my_school_menu
    can :download_school_data, School, school_scope
    can :read, Meter
    can :start_programme, School, school_scope
  end

  # These are permissions for roles with ability to create, manage and view
  # school specific content (school_admin, group_admin, group manager roles)
  def common_school_content_admin_permissions(school_scope, related_school_scope)
    can :start_programme, School, school_scope
    can :manage, Location, school_scope

    can :crud, Programme, related_school_scope
    can :manage, [Activity, Observation, TransportSurvey], related_school_scope
    can :manage, TransportSurvey::Response, transport_survey: related_school_scope

    can %i[show read index], Audit, related_school_scope
  end

  # These are permissions for roles with ability to manage schools (school_admin, group_admin)
  def common_school_admin_permissions(user, school_scope, related_school_scope)
    return unless user.school_admin? || user.group_admin?

    school_group_visibility_permissions(user)
    common_school_content_admin_permissions(school_scope, related_school_scope)

    # Permissions for both school and group admins. These use the scopes defined above so work regardless of
    # type of user
    can %i[
      show show_pupils_dash update manage_school_times manage_users
      show_management_dash read read_restricted_analysis read_restricted_advice manage_settings
    ], School, school_scope

    can :manage, [SchoolTarget, Contact], related_school_scope

    can :show, Cad, related_school_scope
    can :read, Scoreboard, public: false, id: user.default_scoreboard.try(:id)
    can %i[index read], ConsentGrant, related_school_scope
    can %i[index create read update], [ConsentDocument, Meter], related_school_scope

    common_school_admin_meter_permissions(related_school_scope)
    common_school_admin_user_permissions(user, related_school_scope)

    can :download_school_data, School, school_scope
    can :manage, Schools::ManualReading, related_school_scope
  end

  def school_group_visibility_permissions(user)
    # Some group admins have been linked to schools, so that they can get alerts, so this
    # applies to both types of user currently
    return if user.school.blank?

    # Extend default permission to see visible schools with public data to also add permission to
    # view visible schools in the same group that have data sharing set to be 'within_group'
    can %i[show show_pupils_dash], School,
        { data_sharing: :within_group, school_group_id: user.school.school_group_id, visible: true }

    # Can compare own school group, even if not public
    can :show, SchoolGroup, { id: user.school.school_group_id, public: false }
    # Can see messages on school group dashboard for their group
    can :show_management_dash, SchoolGroup, { id: user.school.school_group_id }
  end

  def common_school_admin_meter_permissions(related_school_scope)
    can :activate, Meter, { active: false }.merge(related_school_scope)
    can :deactivate, Meter, { active: true }.merge(related_school_scope)
    can %i[destroy delete], Meter, related_school_scope
    cannot [:destroy, :delete], Meter do |meter|
      meter.amr_data_feed_readings.any?
    end
  end

  def common_school_admin_user_permissions(user, related_school_scope)
    can :manage, User, related_school_scope
    can(:manage, User) { |other_user| other_user.cluster_schools.include?(user.school) }
    cannot :delete, User do |other_user|
      user.id == other_user.id
    end
    # can :manage above would otherwise allow creating privileged accounts, e.g. admin
    cannot :create, User do |other_user|
      %w[staff school_admin student pupil].exclude?(other_user.role)
    end
  end

  def common_group_user_permissions(user)
    can %i[show show_management_dash], SchoolGroup, id: user.school_group_id

    # guards access to the group settings page, individual settings have
    # their own permissions
    can %i[manage_settings view_school_status view_engagement_report], SchoolGroup, id: user.school_group_id
  end

  def common_student_user_permissions(user)
    return unless user.student_user?

    school_scope = { id: user.school_id, visible: true }
    school_user_common_permissions(user)

    can :show_management_dash, School, school_scope
    # Note: prior to refactoring these to TransportSurvey permissions were using related_school_scope which
    # was not defined in the original context, so have changed to match scope in staff, i.e. same school only
    can %i[start read update create], TransportSurvey, school: school_scope
    can %i[read create], TransportSurvey::Response, transport_survey: { school: school_scope }
    # pupils can only read real cost data if their school is set to share data publicly
    can %i[read_restricted_analysis read_restricted_advice], School,
      { id: user.school_id, visible: true, data_sharing: :public }
  end

  def pupil_permissions(user)
    return unless user.pupil?
    common_student_user_permissions(user)
  end

  def student_permissions(user)
    return unless user.student?
    registered_user_permissions(user)
    common_student_user_permissions(user)
  end

  def staff_permissions(user)
    return unless user.staff?

    registered_user_permissions(user)

    school_scope = { id: user.school_id, visible: true }
    school_user_common_permissions(user)

    can :manage, SchoolTarget, school: school_scope

    # These two programme related abilities are unused? In the current user interface pupils can start
    # and restart programmes.
    can :start_programme, School, school_scope
    can :crud, Programme, school: school_scope

    can :manage, TransportSurvey, school: school_scope
    can :manage, TransportSurvey::Response, transport_survey: { school: school_scope }
    # but staff can read real cost data regardless of data sharing
    can %i[read_restricted_analysis read_restricted_advice], School, school_scope
  end

  def school_admin_permissions(user)
    return unless user.school_admin?

    registered_user_permissions(user)

    # School admin users are associated with a school. This scope is used when checking abilities
    # on that school
    school_scope = { id: user.school_id, visible: true }
    # This scope is used when checking for abilities on objects that are associated with a school.
    # We check to ensure that the school is the same as that associated with the user
    related_school_scope = { school_id: user.school_id }

    common_school_admin_permissions(user, school_scope, related_school_scope)

    # Allow them to record activities and actions for their school and any school in their cluster
    can :manage, [Activity, Observation], school_id: user.school_admin_schools.ids

    # Calendars and CalendarEvents aren't associated with schools or groups, so check whether linked to the
    # school
    can %i[show update], Calendar, id: user.school.try(:calendar_id)
    can :manage, CalendarEvent, calendar_id: user.school.try(:calendar_id)

    # School admins can manage an onboarding if not yet started, or if they are in process of
    # completing it
    can :manage, SchoolOnboarding do |onboarding|
      onboarding.created_user.blank? || (onboarding.created_user == user)
    end

    # Show the my school menu
    can :read, :my_school_menu
    can :switch, School
    can :manage, EnergyTariff, tariff_holder: user.school
  end

  # More limited group user role. Intended for project and area groupings in which
  # the login should allow access to manage some aspects of the group, access reports,
  # but not allow access to non-public data. This is because these logins are outside
  # of the main organisation for the school, so "within_group" sharing does not apply
  #
  # If this role were to be used for organisation groups, then would need some
  # additional grants, e.g. ability to see data for schools with "within group" sharing.
  def group_manager_permissions(user)
    return unless user.group_manager?

    registered_user_permissions(user)
    common_group_user_permissions(user)

    school_scope = {
      school: {
        school_groupings: {
          school_group_id: user.school_group_id
        },
        visible: true
      }
    }

    related_school_scope = {
      school: {
        school_groupings: {
          school_group_id: user.school_group_id
        }
      }
    }

    common_school_content_admin_permissions(school_scope, related_school_scope)
  end

  def group_admin_permissions(user)
    return unless user.group_admin?

    registered_user_permissions(user)
    common_group_user_permissions(user)

    # Group users are associated with a school group. This scope is used when checking abilities
    # for objects that are associated with same SchoolGroup
    school_scope = { school_group_id: user.school_group_id, visible: true }
    # This scope is used when checking for abilities on objects that are associated with a school.
    # We check to ensure that the school is in the same group as the user
    related_school_scope = { school: { school_group_id: user.school_group_id } }

    common_school_admin_permissions(user, school_scope, related_school_scope)

    can %i[view_clusters manage_clusters manage_chart_defaults view_secr_report view_digital_signage], SchoolGroup, id: user.school_group_id

    can :manage, SchoolGroupCluster, school_group_id: user.school_group_id
    can :manage, EnergyTariff, tariff_holder: user.school_group
    can :manage, EnergyTariff, related_school_scope

    # Calendars and CalendarEvents aren't associated with schools or groups, so check whether the
    # calender is associated with the group
    can [:show, :update], Calendar do |calendar|
      user.school_group.calendars.include?(calendar)
    end
    can :manage, CalendarEvent do |calendar_event|
      user.school_group.calendars.include?(calendar_event.calendar)
    end
    # A group admin can manage onboarding for any school in their group
    # The onboarding must be associated with the group
    can :manage, SchoolOnboarding do |onboarding|
      onboarding.school_group.present? && user.school_group == onboarding.school_group
    end
  end

  def super_user_permissions(user)
    return unless user.admin? || user.analytics?
    can :manage, :all
    cannot :read, :my_school_menu
  end
end
