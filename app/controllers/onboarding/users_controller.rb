# frozen_string_literal: true

module Onboarding
  class UsersController < BaseController
    def index
      @users = @school_onboarding.school.users.reject { |u| u.id == current_user.id || u.pupil? }
    end

    def new
      @user = @school_onboarding.school.users.new(role: :staff)
      authorize! :create, @user
      respond_to do |format|
        format.html
        format.js
      end
    end

    def edit
      @user = find_user
      authorize! :edit, @user
      respond_to do |format|
        format.html
        format.js
      end
    end

    def create
      @user = build_user
      authorize_user(:create)
      @user.skip_confirmation_notification!
      if @user.save
        redirect_to_users
      else
        render :new
      end
    end

    def update
      @user = find_user
      @user.assign_attributes(user_params)
      authorize_user(:edit)
      if @user.save
        redirect_to_users
      else
        render :edit
      end
    end

    def destroy
      find_user.destroy
      redirect_to onboarding_users_path(@school_onboarding)
    end

    private

    def authorize_user(action)
      authorize! action, @user
      raise ActionController::BadRequest unless %w[staff school_admin].include?(@user.role)
    end

    def find_user
      @school_onboarding.school.users.find(params.expect(:id))
    end

    def build_user
      @school_onboarding.school.users
                        .build(user_params.merge(school: @school_onboarding.school, created_by: current_user))
    end

    def redirect_to_users
      respond_to do |format|
        format.html { redirect_to onboarding_users_path(@school_onboarding) }
        format.js { render js: "window.location='#{onboarding_users_path(@school_onboarding)}'" }
      end
    end

    def user_params
      params.expect(user: %i[name email staff_role_id role preferred_locale])
    end
  end
end
