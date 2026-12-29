# frozen_string_literal: true

require 'rails_helper'

describe ConfirmationsController do
  include Rails.application.routes.url_helpers

  include_context 'with a stubbed audience manager'

  before { request.env['devise.mapping'] = Devise.mappings[:user] }

  describe '#show' do
    let(:user) { create(:user, confirmed_at: nil) }
    let(:token) { user.confirmation_token }

    before do
      user.send_confirmation_instructions
    end

    context 'with HEAD' do
      before do
        head :show, params: { confirmation_token: token }
      end

      it 'does not redirect' do
        expect(response).to be_successful
      end

      it 'does not confirm the user' do
        expect(user.reload.confirmed?).to be(false)
      end
    end

    context 'with GET' do
      before do
        get :show, params: { confirmation_token: token }
      end

      it 'does not redirect' do
        expect(response).to be_successful
      end

      it 'does not confirm the user' do
        expect(user.reload.confirmed?).to be(false)
      end
    end

    context 'without a confirmation token' do
      before do
        create(:pupil)
        get :show
      end

      it 'redirects to the confirmation form' do
        expect(response).to redirect_to(new_user_confirmation_path)
      end
    end

    context 'with an unknown token' do
      before do
        get :show, params: { confirmation_token: 'unknown' }
      end

      it 'redirects to the confirmation form' do
        expect(response).to redirect_to(new_user_confirmation_path)
      end
    end
  end

  describe '#confirm' do
    let(:password) { 'valid password' }
    let(:user_params) { { password: password, password_confirmation: password, terms_accepted: '1' } }

    context 'without a confirmation token' do
      let!(:pupil) { create(:pupil) }
      let!(:school_admin) { create(:school_admin) }

      before do
        post :confirm, params: { user: user_params }
      end

      it 'redirects to the confirmation form' do
        expect(response).to redirect_to(new_user_confirmation_path)
      end

      it 'does not sign anyone in' do
        expect(controller.current_user).to be_nil
      end

      it 'does not change passwords of users without tokens' do
        expect(pupil.reload.valid_password?(password)).to be(false)
        expect(school_admin.reload.valid_password?(password)).to be(false)
      end
    end

    context 'with a blank confirmation token' do
      let!(:pupil) { create(:pupil) }

      before do
        post :confirm, params: { confirmation_token: '', user: user_params }
      end

      it 'redirects to the confirmation form' do
        expect(response).to redirect_to(new_user_confirmation_path)
      end

      it 'does not sign anyone in' do
        expect(controller.current_user).to be_nil
      end

      it 'does not change the password' do
        expect(pupil.reload.valid_password?(password)).to be(false)
      end
    end

    context 'with an unknown token' do
      before do
        post :confirm, params: { confirmation_token: 'unknown', user: user_params }
      end

      it 'redirects to the confirmation form' do
        expect(response).to redirect_to(new_user_confirmation_path)
      end

      it 'does not sign anyone in' do
        expect(controller.current_user).to be_nil
      end
    end

    context 'when the user is already confirmed' do
      let(:user) { create(:user, confirmation_token: 'abc123') }

      before do
        post :confirm, params: { confirmation_token: user.confirmation_token, user: user_params }
      end

      it 'redirects to sign in' do
        expect(response).to redirect_to(new_user_session_path)
      end

      it 'does not sign the user in' do
        expect(controller.current_user).to be_nil
      end

      it 'does not change the password' do
        expect(user.reload.valid_password?(password)).to be(false)
      end
    end

    context 'with a valid token for an unconfirmed user' do
      let(:user) { create(:student, confirmed_at: nil, confirmation_token: 'abc123') }

      before do
        post :confirm, params: { confirmation_token: user.confirmation_token, user: user_params }
      end

      it 'confirms the user' do
        expect(user.reload.confirmed?).to be(true)
      end

      it 'sets the new password' do
        expect(user.reload.valid_password?(password)).to be(true)
      end

      it 'signs the user in' do
        expect(controller.current_user).to eq(user)
      end
    end

    context 'when saving fails' do
      let(:user) { create(:staff, confirmed_at: nil, confirmation_token: 'abc123') }

      before do
        allow(User).to receive(:find_by).and_return(user)
        allow(user).to receive(:save) do
          user.errors.add(:base, 'could not be saved')
          false
        end
        allow(audience_manager).to receive(:subscribe_or_update_contact)
        post :confirm, params: { confirmation_token: user.confirmation_token, user: user_params }
      end

      it 're-renders the registration form' do
        expect(response).to be_successful
      end

      it 'does not sign the user in' do
        expect(controller.current_user).to be_nil
      end

      it 'does not confirm the user' do
        expect(user.reload.confirmed?).to be(false)
      end

      it 'does not subscribe to emails' do
        expect(audience_manager).not_to have_received(:subscribe_or_update_contact)
      end
    end

    context 'without interests params' do
      let(:user) { create(:staff, confirmed_at: nil, confirmation_token: 'abc123') }

      context 'with an invalid password' do
        before do
          post :confirm, params: { confirmation_token: user.confirmation_token,
                                   user: user_params.merge(password: 'short', password_confirmation: 'short') }
        end

        it 're-renders the registration form' do
          expect(response).to be_successful
        end
      end

      context 'with a valid password' do
        before do
          post :confirm, params: { confirmation_token: user.confirmation_token, user: user_params }
        end

        it 'confirms the user' do
          expect(user.reload.confirmed?).to be(true)
        end

        it 'signs the user in' do
          expect(controller.current_user).to eq(user)
        end
      end
    end
  end
end
