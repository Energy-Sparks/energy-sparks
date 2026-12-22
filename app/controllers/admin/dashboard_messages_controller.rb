# frozen_string_literal: true

module Admin
  class DashboardMessagesController < AdminController
    load_and_authorize_resource :school_group, instance_name: 'messageable'
    load_and_authorize_resource :school, instance_name: 'messageable'
    load_and_authorize_resource :dashboard_message

    def new
      @dashboard_message = @messageable.dashboard_messages.build
    end

    def edit; end

    def create
      @dashboard_message = @messageable.dashboard_messages.build(dashboard_message_params)
      if @dashboard_message.save
        redirect_to params[:redirect_back], notice: "#{@messageable.model_name.human} dashboard message created"
      else
        render :edit
      end
    end

    def update
      @dashboard_message.attributes = dashboard_message_params
      if @dashboard_message.save
        redirect_to params[:redirect_back], notice: "#{@messageable.model_name.human} dashboard message saved"
      else
        render :edit
      end
    end

    def destroy
      @dashboard_message.destroy!
      redirect_to params[:redirect_back] || request.referer,
                  notice: "#{@messageable.model_name.human} dashboard message removed"
    end

    private

    def dashboard_message_params
      params.expect(dashboard_message: [:message])
    end
  end
end
