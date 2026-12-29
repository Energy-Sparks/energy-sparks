# frozen_string_literal: true

class ConfirmationsController < Devise::ConfirmationsController
  include AlertContactCreator
  include NewsletterSubscriber

  before_action :set_minimum_password_length, only: %i[show confirm]
  before_action :set_email_types
  before_action :find_and_check_resource, only: %i[show confirm], unless: -> { request.head? }

  helper_method :subscribe_to_alerts?

  def show
    return head(:ok) if request.head?

    set_form_options(resource, true)
    render :show
  end

  def confirm
    assign_registration_attributes

    if resource.valid? && resource.terms_accepted && resource.save
      complete_registration
    else
      set_form_options(resource, false)
      respond_with_navigational(resource.errors, status: :unprocessable_entity) { render :show }
    end
  end

  private

  def find_and_check_resource
    self.resource = resource_class.find_by(confirmation_token: params[:confirmation_token])
    redirect_to new_user_confirmation_path and return if resource.nil? || params[:confirmation_token].blank?

    redirect_if_confirmed
  end

  def redirect_if_confirmed
    return unless resource.confirmed?

    if current_user
      flash[:error] = I18n.t('devise.failure.already_authenticated')
      redirect_to after_sign_in_path_for(resource)
    else
      flash[:error] = I18n.t('errors.messages.already_confirmed')
      redirect_to new_session_path(resource_name)
    end
  end

  def assign_registration_attributes
    resource.assign_attributes(**resource_params.permit(:password, :password_confirmation, :terms_accepted),
                               confirmed_at: Time.zone.now, # setting confirmed means password validation is now active
                               preferred_locale: resource_params[:preferred_locale] || 'en')
  end

  def complete_registration
    subscribe_to_emails(resource)
    devise_sign_in(resource)
    flash[:success] = I18n.t('devise.confirmations.confirmed')
    respond_with resource, location: after_resetting_password_path_for(resource)
  end

  def set_form_options(resource, default_interests)
    @allow_alerts = allow_alerts?(resource)
    @can_subscribe_newsletter = can_subscribe_newsletter?(resource)
    return unless @can_subscribe_newsletter

    @interests = default_interests ? default_interests(resource) : interests_from_params
  end

  def subscribe_to_emails(resource)
    create_or_update_alert_contact(resource.school, resource) if subscribe_to_alerts?
    subscribe_newsletter(resource, params.permit(interests: {})) if can_subscribe_newsletter?(resource)
  end

  # Same as usual Devise sign-in step following resetting password
  def devise_sign_in(resource)
    resource.after_database_authentication
    sign_in(resource_name, resource)
  end

  def after_resetting_password_path_for(resource)
    resource_class.sign_in_after_reset_password ? after_sign_in_path_for(resource) : new_session_path(resource_name)
  end

  def allow_alerts?(resource)
    resource&.school&.present?
  end

  def can_subscribe_newsletter?(resource)
    !resource&.student_user?
  end
end
