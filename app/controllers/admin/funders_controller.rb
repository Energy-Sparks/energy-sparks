module Admin
  class FundersController < AdminController
    before_action :enable_bootstrap5

    load_and_authorize_resource

    def index
      @funders = Funder.all.order(name: :asc)
    end

    def show
      @funding_summary = ::Commercial::Contract.current_contract_holder_summaries.first { |s| s[:id] == @funder.id }
    end

    def new
    end

    def edit
    end

    def create
      if @funder.save
        redirect_to(admin_funders_path, notice: 'Funder was successfully created')
      else
        render :new
      end
    end

    def update
      if @funder.update(funder_params)
        redirect_to(admin_funders_path, notice: 'Funder was successfully updated.')
      else
        render :edit
      end
    end

    def destroy
      if @funder.destroy
        redirect_to(admin_funders_path, alert: 'Funder was successfully deleted.')
      else
        redirect_to(admin_funders_path, alert: @funder.errors.full_messages.to_sentence)
      end
    end

    private

    def funder_params
      params.require(:funder).permit(:name, :invoiced, :invoiced_as)
    end
  end
end
