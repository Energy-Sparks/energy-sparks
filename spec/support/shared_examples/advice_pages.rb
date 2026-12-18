RSpec.shared_examples 'an advice page' do
  def expect_advice_breadcrumbs
    within '.page-breadcrumb' do
      ['Schools', school.name, school.school_group&.name].compact.each do |name|
        expect(page).to have_link(name)
      end
      expect(page).to have_text('Advice')
    end
  end

  def expect_advice_page_nav
    within '.advice-page-nav' do
      expect(page).to have_content(I18n.t('advice_pages.nav.overview'))
      expect(page).to have_content(I18n.t("advice_pages.nav.pages.#{key}"))
    end
  end

  it 'shows advice breadcrumbs and navigation', :aggregate_failures do
    expect_advice_breadcrumbs
    expect_advice_page_nav
  end
end

RSpec.shared_examples 'it responds to HEAD requests' do
  [:insights, :analysis, :learn_more].each do |action|
    it "return :ok with HEAD request to #{action}" do
      process :head, polymorphic_path([action, school, :advice, advice_page.key.to_sym])
      expect(response).to have_http_status(:ok)
    end
  end
end

RSpec.shared_examples 'an advice page tab' do |tab:|
  it_behaves_like 'an advice page'

  def expect_advice_tab_title
    expect(page).to have_content(expected_page_title)
  end

  def expect_advice_tab_breadcrumb
    within '.page-breadcrumb' do
      expect(page).to have_link('Advice')
      expect(page).to have_text(expected_page_title)
    end
  end

  def expect_advice_tab_active(tab)
    expect(page).to have_link(tab, class: 'active')
  end

  def expect_other_advice_tabs_inactive(tab)
    ['Insights', 'Analysis', 'Learn More'].excluding(tab).each do |option|
      expect(page).not_to have_link(option, class: 'active')
    end
  end

  def expect_learn_more_content
    within '.advice-page-tabs' do
      expect(page).to have_text(advice_page.learn_more.body.to_html)
    end
  end

  def expect_insights_recommendations
    within '.advice-page-tabs' do
      expect(page).to have_text('What should you do next?')
    end
  end

  it 'shows the expected tab content and navigation', :aggregate_failures do
    expect_advice_tab_title
    expect_advice_tab_breadcrumb
    expect_advice_tab_active(tab)
    expect_other_advice_tabs_inactive(tab)
    expect_learn_more_content if tab == 'Learn More'
    expect_insights_recommendations if tab == 'Insights'
  end

  it 'shows 410 for an inactive school' do
    school.update(active: false)
    refresh
    expect(page.status_code).to eq(410)
  end

  context 'when restricted' do
    before do
      advice_page.update(restricted: true)
      refresh
    end

    it 'still shows the analysis' do
      expect(page).to have_content(expected_page_title)
    end
  end
end

RSpec.shared_examples 'an advice page NOT showing electricity data warning' do
  it 'does NOT show data warning' do
    expect(page).not_to have_content('We have not received data for your electricity usage for over thirty days')
  end
end

RSpec.shared_examples 'an advice page showing electricity data warning' do
  it 'does show data warning' do
    expect(page).to have_content('We have not received data for your electricity usage for over thirty days')
  end
end

RSpec.shared_examples 'an advice page with an alert notice' do |link: false|
  it 'shows the notice' do
    within('.alerts-component') do
      expect(page).to have_content(expected_notice)
    end
  end

  it 'has a link in the notice', if: link do
    within('.alerts-component') do
      expect(page).to have_link('View analysis')
    end
  end
end
