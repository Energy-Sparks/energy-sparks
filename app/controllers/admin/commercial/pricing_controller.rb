# frozen_string_literal: true

module Admin::Commercial
  class PricingController < AdminController
    def show
      @product  = find_product(pricing_params[:product_id])
      @contract = find_contract(pricing_params[:contract_id])

      @start_date = start_date
      if @contract&.end_date && @start_date > @contract.end_date
        redirect_to admin_commercial_pro_rata_pricing_path,
                    alert: 'Start date cannot be after contract end date' and return
      end

      @price = calculate_price(@product, @contract, @start_date)
    end

    def pro_rata
      if start_date > end_date
        redirect_to admin_commercial_pro_rata_pricing_path, alert: 'Start date cannot be after end date' and return
      end

      @product = Commercial::Product.default_product
      @contract = Commercial::Contract.build(
        product: @product,
        start_date: start_date,
        end_date: end_date,
        agreed_school_price: cast_param_or_default(pricing_params[:agreed_school_price],
                                                   default: @product.mat_price,
                                                   type: :to_f)
      )

      @price = calculate_price(@product, @contract)
    end

    private

    def calculate_price(product, contract, licence_start_date = nil)
      @number_of_pupils = cast_param_or_default(pricing_params[:number_of_pupils], default: 1)
      @number_of_meters = cast_param_or_default(pricing_params[:number_of_meters], default: 1)
      @private_account  = boolean_param(pricing_params[:private_account])

      Commercial::PriceCalculator.new.calculate(
        product:,
        contract:,
        number_of_pupils: @number_of_pupils,
        number_of_meters: @number_of_meters,
        private_account: @private_account,
        licence_start_date:
      )
    end

    def pricing_params
      params.fetch(:pricing, {})
    end

    def find_product(id)
      return Commercial::Product.default_product if id.blank?

      Commercial::Product.find(id)
    end

    def find_contract(id)
      return nil if id.blank?

      Commercial::Contract.find_by(id: id)
    end

    def start_date
      return Time.zone.tomorrow if pricing_params[:start_date].blank?

      Date.parse(pricing_params[:start_date])
    end

    def end_date
      return Time.zone.today.next_year if pricing_params[:end_date].blank?

      Date.parse(pricing_params[:end_date])
    end

    def cast_param_or_default(value, default:, type: :to_i)
      value.present? ? value.public_send(type) : default
    end

    def boolean_param(value)
      ActiveModel::Type::Boolean.new.cast(value)
    end
  end
end
