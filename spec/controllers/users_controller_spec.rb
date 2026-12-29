# frozen_string_literal: true

require 'rails_helper'

describe UsersController do
  let(:school) { create(:school) }
  let(:signed_in_user) { create(:school_admin, school:) }

  before do
    request.env['devise.mapping'] = Devise.mappings[:user]
    sign_in signed_in_user
  end

  describe 'PATCH #update' do
    context 'when a school admin edits a user from another school in their cluster' do
      let(:other_school) { create(:school) }
      let(:other_admin) { create(:school_admin, school: other_school, cluster_schools: [school]) }

      it 'does not change the email' do
        expect do
          patch :update, params: { id: other_admin.to_param, user: { email: 'attacker@test.com' } }
        end.not_to(change { other_admin.reload.email })
      end
    end

    context 'when a user edits their own account' do
      let(:user) { signed_in_user }

      it 'updates the email' do
        patch :update, params: { id: user.to_param, user: { email: 'updated@test.com' } }
        expect(user.reload.email).to eq('updated@test.com')
      end
    end

    context 'when an admin edits another user' do
      let(:signed_in_user) { create(:admin) }
      let(:user) { create(:school_admin, school:) }

      it 'updates the email' do
        patch :update, params: { id: user.to_param, user: { email: 'updated@test.com' } }
        expect(user.reload.email).to eq('updated@test.com')
      end
    end
  end
end
