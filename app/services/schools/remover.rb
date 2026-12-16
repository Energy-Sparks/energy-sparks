# frozen_string_literal: true

module Schools
  class Remover
    class Error < StandardError; end

    def initialize(school, archive: false)
      @school = school
      @archive = archive
    end

    def school_ready?
      !@school.visible?
    end

    def meters_ready?
      @school.meters.active.empty?
    end

    def users_ready?
      # Requires all school users are access locked except those linked to another school
      return true if @school.users.all?(&:inactive?)

      all_unlocked_users_are_linked_to_other_schools?
    end

    def can_remove_school?
      meters_ready? && users_ready? && school_ready?
    end

    def remove_school!
      raise Schools::Remover::Error, 'Cannot remove school while it is still visible' if @school.visible?

      @school.transaction do
        delete_school_issues if @school.update!({ active: false, process_data: false }.merge(inactive_dates))
        @school&.school_group&.touch # rubocop:disable Rails/SkipsModelValidations
      end
      SchoolArchivedMailer.archived(@school) if @archive
    end

    def reenable_school!
      raise Schools::Remover::Error, 'Cannot reenable an active school' if @school.active?

      @school.transaction do
        @school.update(active: true, removal_date: nil, archived_date: nil)
      end
    end

    def remove_users! # rubocop:todo Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
      raise Schools::Remover::Error, 'Cannot remove users while school is still visible' if @school.visible?

      @school.transaction do
        @school.users.each do |user|
          next if other_active_schools?(user) && @archive

          if other_active_schools?(user)
            user.remove_school(@school)
            switch_to_active_school(user)
          elsif user.confirmed?
            # Lock account if user has no other active schools
            user.contacts.for_school(@school).first&.destroy unless @archive
            user.disable!
          else
            user.destroy
          end
        end
      end
    end

    def remove_meters!
      raise Schools::Remover::Error, 'Cannot remove meters while school is still visible' if @school.visible?

      @school.transaction do
        @school.meters.each do |meter|
          remove_meter(meter)
        end
      end
    end

    private

    def other_active_schools?(user) = user.cluster_schools.active.excluding(user.school).any?

    # remove_school switches the user to their last remaining cluster school, which may be inactive.
    # If the user still has an active school, make sure that becomes their main school.
    def switch_to_active_school(user)
      return if user.school.nil? || user.school.active?

      active_school = user.cluster_schools.active.first
      user.update!(school: active_school) if active_school
    end

    def all_unlocked_users_are_linked_to_other_schools?
      # Return false if none of the unlocked users have other schools
      return false if unlocked_users_linked_to_another_school_ids.empty?

      # Confirm *all* unlocked users have other schools
      (unlocked_user_ids - unlocked_users_linked_to_another_school_ids).empty?
    end

    def unlocked_users_linked_to_another_school_ids
      @unlocked_users_linked_to_another_school_ids ||= unlocked_users_linked_to_another_school.pluck(:id)
    end

    def unlocked_users_linked_to_another_school
      User.find_school_users_linked_to_other_schools(school_id: @school.id, user_ids: unlocked_user_ids)
    end

    def unlocked_user_ids
      @unlocked_user_ids ||= @school.users.reject(&:inactive?).pluck(:id)
    end

    def delete_school_issues
      return if @archive

      IssueMeter.where(meter: @school.meters).delete_all
      @school.issues.delete_all
    end

    def inactive_dates
      if @archive
        { archived_date: Time.zone.today, removal_date: nil }
      else
        { removal_date: Time.zone.today } # Don't blat archive_date
      end
    end

    def remove_meter(meter)
      service = MeterManagement.new(meter)
      service.deactivate_meter!
      service.remove_data!(archive: @archive)
    end
  end
end
