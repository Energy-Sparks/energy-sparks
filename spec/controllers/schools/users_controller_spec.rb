# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Schools::UsersController do
  let(:school) { create(:school) }

  before do
    request.env['devise.mapping'] = Devise.mappings[:user]
  end

  describe 'PATCH #update' do
    context 'when a school admin tries to change their own role' do
      let(:user) { create(:school_admin, school:) }

      before do
        sign_in user
        patch :update, params: { school_id: school.to_param, id: user.to_param,
                                 user: { name: 'New name', role: 'admin' } }
      end

      it 'does not change the role' do
        expect(user.reload.role).to eq('school_admin')
      end

      it 'still updates other attributes' do
        expect(user.reload.name).to eq('New name')
      end
    end

    context 'when a staff user tries to change their own role' do
      let(:user) { create(:staff, school:) }

      before { sign_in user }

      it 'does not change the role' do
        patch :update, params: { school_id: school.to_param, id: user.to_param,
                                 user: { name: 'New name', role: 'admin' } }
        expect(user.reload.role).to eq('staff')
      end
    end

    context 'when a school admin edits a user from another school' do
      let(:admin) { create(:school_admin, school:) }
      let(:other_school) { create(:school) }
      let(:other_admin) { create(:school_admin, school: other_school, cluster_schools: [school]) }
      let(:params) do
        { school_id: school.to_param, id: other_admin.to_param,
          user: { name: 'New name', email: 'attacker@test.com' } }
      end

      before { sign_in admin }

      it 'does not change the email' do
        expect { patch(:update, params:) }.not_to(change { other_admin.reload.email })
      end

      it 'still updates other attributes' do
        patch(:update, params:)
        expect(other_admin.reload.name).to eq('New name')
      end
    end

    context 'when a school admin edits a user in their own school' do
      let(:admin) { create(:school_admin, school:) }
      let(:staff_user) { create(:staff, school:) }

      before { sign_in admin }

      it 'updates the email' do
        patch :update, params: { school_id: school.to_param, id: staff_user.to_param,
                                 user: { email: 'updated@test.com' } }
        expect(staff_user.reload.email).to eq('updated@test.com')
      end
    end
  end

  describe 'POST #create' do
    let(:user) { create(:school_admin, school:) }
    let(:staff_role) { create(:staff_role, :teacher) }

    before { sign_in user }

    context 'with a privileged role' do
      let(:params) do
        { school_id: school.to_param, user: { name: 'Escalated', email: 'escalated@test.com', role: 'admin' } }
      end

      it 'rejects the request' do
        post(:create, params:)
        expect(response).to redirect_to(root_path)
      end

      it 'does not create a user' do
        expect { post(:create, params:) }.not_to change(User, :count)
      end
    end

    context 'with a creatable role' do
      it 'creates a staff user' do
        post :create, params: { school_id: school.to_param, new_user_form: '',
                                user: { name: 'A Teacher', email: 'teacher@test.com', role: 'staff',
                                        staff_role_id: staff_role.id } }
        created = User.find_by(email: 'teacher@test.com')
        expect(created).to be_present
        expect(created.role).to eq('staff')
        expect(created.school).to eq(school)
      end
    end
  end

  describe 'POST #make_school_admin' do
    context 'when a staff user tries to promote themselves' do
      let(:staff_user) { create(:staff, school:) }

      before do
        sign_in staff_user
        post :make_school_admin, params: { school_id: school.to_param, id: staff_user.to_param }
      end

      it 'rejects the request' do
        expect(response).to redirect_to(root_path)
      end

      it 'does not change the role' do
        expect(staff_user.reload.role).to eq('staff')
      end
    end

    context 'when a staff user tries to promote another staff user' do
      let(:staff_user) { create(:staff, school:) }
      let(:other_staff) { create(:staff, school:) }

      before { sign_in staff_user }

      it 'does not change the role' do
        post :make_school_admin, params: { school_id: school.to_param, id: other_staff.to_param }
        expect(other_staff.reload.role).to eq('staff')
      end
    end

    context 'when a student tries to promote themselves' do
      let(:student) { create(:student, school:) }

      before { sign_in student }

      it 'does not change the role' do
        post :make_school_admin, params: { school_id: school.to_param, id: student.to_param }
        expect(student.reload.role).to eq('student')
      end
    end

    context 'when a school admin promotes a staff user' do
      let(:admin) { create(:school_admin, school:) }
      let(:staff_user) { create(:staff, school:) }

      before do
        sign_in admin
        post :make_school_admin, params: { school_id: school.to_param, id: staff_user.to_param }
      end

      it 'promotes the staff user to school_admin' do
        expect(staff_user.reload.role).to eq('school_admin')
      end

      it 'redirects to the school users page' do
        expect(response).to redirect_to(school_users_path(school))
      end
    end
  end
end
