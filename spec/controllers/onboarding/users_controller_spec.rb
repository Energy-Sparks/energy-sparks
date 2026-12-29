# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Onboarding::UsersController do
  let(:onboarding) { create(:school_onboarding, :with_school) }
  let(:staff_role) { create(:staff_role, :teacher) }

  before do
    request.env['devise.mapping'] = Devise.mappings[:user]
    sign_in onboarding.created_user
  end

  describe 'POST #create' do
    context 'with a privileged role' do
      it 'rejects the request' do
        post :create, params: { onboarding_id: onboarding.to_param,
                                user: { name: 'Escalated', email: 'escalated@test.com', role: 'admin',
                                        staff_role_id: staff_role.id } }
        expect(response).to redirect_to(root_path)
      end

      it 'does not create a user' do
        expect do
          post :create, params: { onboarding_id: onboarding.to_param,
                                  user: { name: 'Escalated', email: 'escalated@test.com', role: 'admin',
                                          staff_role_id: staff_role.id } }
        end.not_to change(User, :count)
      end
    end

    context 'with a school-level role not offered by the form' do
      it 'rejects the request' do
        expect do
          post :create, params: { onboarding_id: onboarding.to_param,
                                  user: { name: 'A Student', email: 'student@test.com', role: 'student',
                                          staff_role_id: staff_role.id } }
        end.to raise_error(ActionController::BadRequest)
      end
    end

    context 'without a role' do
      it 'rejects the request and does not create a user' do
        expect do
          post :create, params: { onboarding_id: onboarding.to_param,
                                  user: { name: 'No Role', email: 'norole@test.com', staff_role_id: staff_role.id } }
        end.not_to change(User, :count)
        expect(response).to redirect_to(root_path)
      end
    end

    context 'with an allowed role' do
      it 'creates a staff user' do
        post :create, params: { onboarding_id: onboarding.to_param,
                                user: { name: 'A Teacher', email: 'teacher@test.com', role: 'staff',
                                        staff_role_id: staff_role.id } }
        created = User.find_by(email: 'teacher@test.com')
        expect(created).to be_present
        expect(created.role).to eq('staff')
      end
    end
  end

  describe 'PATCH #update' do
    let(:user) { create(:staff, school: onboarding.school) }

    context 'with a role outside the allowed list' do
      it 'rejects the request and does not change the role' do
        expect do
          patch :update, params: { onboarding_id: onboarding.to_param, id: user.to_param,
                                   user: { name: 'New name', role: 'admin' } }
        end.to raise_error(ActionController::BadRequest)
        expect(user.reload.role).to eq('staff')
      end
    end

    context 'with an allowed role' do
      it 'updates the user' do
        patch :update, params: { onboarding_id: onboarding.to_param, id: user.to_param,
                                 user: { name: 'New name', role: 'school_admin', staff_role_id: staff_role.id } }
        expect(user.reload.role).to eq('school_admin')
        expect(user.name).to eq('New name')
      end
    end

    context 'without a role' do
      it 'updates other attributes and keeps the role' do
        patch :update, params: { onboarding_id: onboarding.to_param, id: user.to_param,
                                 user: { name: 'New name' } }
        expect(user.reload.name).to eq('New name')
        expect(user.role).to eq('staff')
      end
    end
  end
end
