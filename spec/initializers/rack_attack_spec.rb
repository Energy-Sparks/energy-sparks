# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Rack::Attack logins/email throttle', type: :request do
  subject(:throttle) { Rack::Attack.throttles['logins/email'] }

  # Derive the email field name from the rendered sign-in form so the tests track the
  # form's actual param structure (e.g. user[email]) instead of hardcoding it.
  let(:email_field_name) do
    get new_user_session_path
    Nokogiri::HTML(response.body).at_css('input[type="email"]')['name']
  end

  def sign_in_params(email)
    Rack::Utils.parse_nested_query("#{email_field_name}=#{email}")
  end

  def sign_in_request(email: 'victim@test.com', path: '/users/sign_in', method: 'POST')
    params = sign_in_params(email)
    env = Rack::MockRequest.env_for(path, method:, params:)
    Rack::Attack::Request.new(env)
  end

  describe 'discriminator' do
    it 'reads the email from the field the sign-in form actually submits' do
      expect(throttle.block.call(sign_in_request)).to eq('victim@test.com')
    end

    it 'returns nil when no email is submitted' do
      params = sign_in_params('')
      env = Rack::MockRequest.env_for('/users/sign_in', method: 'POST', params:)
      expect(throttle.block.call(Rack::Attack::Request.new(env))).to be_nil
    end
  end
end
