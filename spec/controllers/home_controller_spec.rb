# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HomeController do
  describe 'GET #index' do
    context 'when the user is not signed in' do
      it 'loads the homepage' do
        get :index
        expect(response).to render_template('index')
      end
    end

    context 'when the user is signed in' do
      context 'and the user has a school' do
        it 'redirects to the school page' do
          school = create(:school)
          sign_in_user(:school_admin, school.id)
          get :index
          expect(response).to redirect_to(school_path(school))
        end
      end
    end
  end

  describe 'GET #enrol' do
    context with_feature: :enrol_page_updates do
      it 'renders the enrol page' do
        get :enrol
        expect(response).to render_template(:enrol)
      end
    end

    context without_feature: :enrol_page_updates do
      it 'redirects to the product page' do
        get :enrol
        expect(response).to redirect_to(product_path)
      end
    end
  end

  describe 'GET #enrol_our_school' do
    context with_feature: :enrol_page_updates do
      it 'redirects to the enrol page' do
        get :enrol_our_school
        expect(response).to redirect_to(enrol_path)
      end
    end

    context without_feature: :enrol_page_updates do
      it 'renders the enrol our school page' do
        get :enrol_our_school
        expect(response).to render_template(:enrol_our_school)
      end
    end
  end
end
