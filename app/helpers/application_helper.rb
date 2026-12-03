module ApplicationHelper
  include Pagy::Method
  include ActionView::Helpers::TagHelper
  include ActionView::Helpers::NumberHelper

  def nice_date_times(datetime, options = {})
    return '' if datetime.nil?

    if options[:localtime] && Rails.application.config.display_timezone
      datetime = datetime.in_time_zone(Rails.application.config.display_timezone)
    end
    if options[:short_date]
      "#{short_dates(datetime)} #{nice_times_only(datetime)}"
    else
      "#{nice_dates(datetime)} #{nice_times_only(datetime)}"
    end
  end

  def nice_times_only(datetime)
    return '' if datetime.nil?

    datetime.strftime('%H:%M')
  end

  def nice_dates(date)
    date ? date.to_fs(:es_full) : ''
  end

  def short_dates(date, humanise: false)
    return '' unless date
    return t('application_helper.short_dates.today') if humanise && date.today?

    date ? date.to_fs(:es_short) : ''
  end

  def nice_date_times_today(datetime)
    datetime.today? ? "#{nice_times_only(datetime)} today" : short_dates(datetime)
  end

  def human_counts(collection)
    case collection.count
    when 0
      t('application_helper.human_counts.no_times')
    when 1
      t('application_helper.human_counts.once')
    when 2
      t('application_helper.human_counts.twice')
    else
      t('application_helper.human_counts.several_times')
    end
  end

  def nice_dates_from_timestamp(timestamp)
    return '' if timestamp.nil?

    datetime = DateTime.strptime(timestamp.to_s, '%s')
    nice_dates(datetime)
  end

  def date_range_from_reading_gaps(readings_chunks)
    readings_chunks.map do |chunk|
      "#{chunk.size} days (#{short_dates(chunk.first.reading_date)} to #{short_dates(chunk.last.reading_date)})"
    end.join('<br>').html_safe
  end

  def active(bool = true)
    bool ? '' : 'bg-warning'
  end

  def display_last_signed_in_as(user)
    user.last_sign_in_at ? user.last_sign_in_at.strftime('%d/%m/%Y %H:%M') : '-'
  end

  def options_from_collection_for_select_with_data(collection, value_method, text_method, selected = nil, data = {})
    options = collection.map do |element|
      [element.send(text_method), element.send(value_method), data.map do |k, v|
        { "data-#{k}" => element.send(v) }
      end].flatten
    end
    selected, disabled = extract_selected_and_disabled(selected)
    select_deselect = {}
    select_deselect[:selected] = extract_values_from_collection(collection, value_method, selected)
    select_deselect[:disabled] = extract_values_from_collection(collection, value_method, disabled)

    options_for_select(options, select_deselect)
  end

  def class_for_last_date(last_date)
    if last_date.nil?
      'table-light'
    elsif last_date < 30.days.ago
      'table-danger'
    elsif last_date < 5.days.ago
      'table-warning'
    else
      'table-success'
    end
  end

  def missing_dates(dates)
    return unless dates.count > 0

    dates.count
  end

  def status_for_alert_colour(colour)
    return :neutral if colour.nil?

    colour
  end

  def class_for_alert_colour(colour)
    return class_for_alert_colour(:unknown) if colour.nil?

    case colour.to_sym
    when :negative then 'bg-negative'
    when :neutral then 'bg-neutral'
    when :positive then 'bg-positive'
    else 'bg-secondary'
    end
  end

  def temperature_cell_colour(temperature)
    if temperature >= 19
      'bg-negative'
    elsif temperature < 18
      'bg-neutral'
    else
      'bg-positive'
    end
  end

  def target_percent_cell_colour(percent)
    return unless percent

    if percent > 0.0
      'bg-negative-dark'
    else
      'bg-positive-dark'
    end
  end

  def class_for_alert_rating(rating)
    return class_for_alert_colour(:unknown) if rating.nil?

    if rating > 9
      class_for_alert_colour(:positive)
    elsif rating > 6
      class_for_alert_colour(:neutral)
    else
      class_for_alert_colour(:negative)
    end
  end

  def class_for_boolean(boolean)
    boolean ? 'bg-success' : 'bg-danger'
  end

  def spinner_icon
    content_class = 'fa fa-spinner fa-spin'
    content_tag(:i, nil, class: content_class)
  end

  def icon(style, name, **kwargs)
    content_class = "#{style} fa-#{name}"
    kwargs[:class] = kwargs[:class] ? "#{kwargs[:class]} #{content_class}" : content_class
    content_tag(:i, nil, **kwargs)
  end

  # Font Awesome has no England, Wales or Scotland flags, so use emoji for the
  # country filters
  def country_flag(country)
    {
      'england' => '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
      'scotland' => '🏴󠁧󠁢󠁳󠁣󠁴󠁿',
      'wales' => '🏴󠁧󠁢󠁷󠁬󠁳󠁿'
    }[country.to_s]
  end

  def fa_icon(icon_type, **)
    icon('fas', icon_type, **)
  end

  def fab_icon(icon_type, **)
    icon('fab', icon_type, **)
  end

  def fal_icon(icon_type, **)
    icon('fal', icon_type, **)
  end

  def far_icon(icon_type, **)
    icon('far', icon_type, **)
  end

  def alert_type_icon(alert_type, size = nil)
    icon = alert_type.fuel_type.nil? ? 'calendar-alt' : fuel_type_icon(alert_type.fuel_type)
    icon += " #{size}" if size
    icon
  end

  def alert_icon(alert, size = nil)
    alert_type_icon(alert.alert_type, size)
  end

  def fuel_type_icon(fuel_type)
    return nil unless fuel_type

    case fuel_type.to_sym
    when :electricity
      'bolt'
    when :gas
      'fire'
    when :solar_pv
      'sun'
    when :storage_heater, :storage_heaters
      'fire-alt'
    when :exported_solar_pv
      'arrow-right'
    end
  end

  def fuel_type_image(fuel_type)
    image_tag "email/#{fuel_type_icon(fuel_type)}.png", width: '20px', height: '20px'
  end

  def fuel_type_background_class(fuel_type)
    case fuel_type.to_sym
    when :electricity
      'bg-electric-light'
    when :gas
      'bg-gas-light'
    when :solar_pv, :exported_solar_pv
      'bg-solar-light'
    when :storage_heater, :storage_heaters
      'bg-storage-light'
    end
  end

  def fuel_type_class(fuel_type)
    case fuel_type.to_sym
    when :electricity
      'text-electric'
    when :gas
      'text-gas'
    when :solar_pv, :exported_solar_pv
      'text-solar'
    when :storage_heater, :storage_heaters
      'text-storage'
    end
  end

  def label_is_energy_plus?(label)
    label.is_a?(String) && label.start_with?('Energy') && label.length > 6
  end

  def tidy_label(current_label)
    current_label = sort_out_dates_when_tidying_labels(current_label) if label_is_energy_plus?(current_label)
    current_label
  end

  def tidy_and_keep_label(current_label)
    label_bit = current_label.scan(/\d+|[A-Za-z]+/).shift
    label_bit + ' ' + sort_out_dates_when_tidying_labels(current_label)
  end

  def sort_out_dates_when_tidying_labels(current_label)
    date_to_and_from = current_label.scan(/\d+|[A-Za-z]+/).drop(1).each_slice(4).to_a

    if date_to_and_from.size > 1 && date_to_and_from[0][3] != date_to_and_from[1][3]
      date_to_and_from[0].delete_at(0)
      date_to_and_from[1].delete_at(0)
    end
    date_to_and_from.map { |bit| bit.join(' ') }.join(' - ')
  end

  def format_school_time(school_time)
    return school_time if school_time.blank?

    format('%04d', school_time).insert(2, ':')
  end

  # When decimals are true, round only to nearest penny and format. Otherwise just format the price
  def format_price(price, decimals: true)
    return '£0.00' unless price.present?

    amount = BigDecimal(price.to_s)

    if decimals
      rounded = amount.round(2)
      raw = format('%.2f', rounded)
      integer, decimal = raw.split('.')

      formatted_int = ActiveSupport::NumberHelper.number_to_delimited(integer)
      "£#{formatted_int}.#{decimal}"
    else
      integer = amount.truncate.to_i
      formatted_int = ActiveSupport::NumberHelper.number_to_delimited(integer)
      "£#{formatted_int}"
    end
  end

  def table_headers_from_array(array)
    header = array[0]
    header.map do |column|
      html_class = column == header.first ? '' : 'text-center'
      [column, html_class]
    end
  end

  def table_body_from_array(array)
    array[1, array.length - 1]
  end

  def table_row_from_array(row)
    row.map do |column|
      html_class = column == row.first ? '' : 'text-right'
      [column, html_class]
    end
  end

  def y_n(boolean)
    boolean ? I18n.t('common.labels.yes_label') : I18n.t('common.labels.no_label')
  end

  def y_n_badge(boolean)
    content_tag(:span, y_n(boolean), class: "badge #{boolean ? 'text-bg-success' : 'text-bg-danger'}")
  end

  def checkmark(boolean, on_class: 'text-success', off_class: 'text-danger')
    fa_icon(boolean ? "check-circle #{on_class}" : "times-circle #{off_class}")
  end

  def stars(rating)
    out_of_five = [(rating.round / 2.0), 0.5].max # enforce at least a half star
    full_stars = out_of_five.to_i
    half_stars = out_of_five.round == out_of_five ? 0 : 1
    empty_stars = 5 - full_stars - half_stars

    (Array.new(full_stars) { fa_icon('star') } +
     Array.new(half_stars) { fa_icon('star-half-alt') } +
     Array.new(empty_stars) { far_icon('star') }).compact.inject(&:+)
  end

  def up_downify(text, sanitize: true)
    return if text.nil? || text == '-'

    icon = if text.match?(/^\+/)
             fa_icon('arrow-circle-up')
           elsif text.match?(/increased/)
             fa_icon('arrow-circle-up')
           elsif text.match?(/^-/)
             fa_icon('arrow-circle-down')
           elsif text.match?(/decreased/)
             fa_icon('arrow-circle-down')
           else
             ''
           end
    text = sanitize(text) if sanitize
    (text + ' ' + icon).html_safe
  end

  def safely
    yield
  rescue StandardError => e
    e.message
  end

  def print_meter_attribute(meter_attribute)
    sanitize(ap(MeterAttribute.to_analytics([meter_attribute]), index: false, plain: true))
  rescue StandardError => e
    e.message
  end

  def print_meter_attributes(school, index = false, plain = true)
    sanitize ap(school.meter_attributes_to_analytics, index: index, plain: plain)
  rescue StandardError => e
    e.message
  end

  def warnings_from_warning_types(warning_types)
    warning_types.map { |w| AmrReadingData::WARNINGS[AmrReadingWarning::WARNINGS[w]] }.join(', ')
  end

  def other_field_name(category_title)
    words = category_title.upcase.split
    if words.size > 1
      'OTHER_' + words.map(&:first).join
    else
      'OTHER_' + words.first
    end
  end

  def tariff_anchor(meter)
    "#{meter.mpan_mprn}-tariff"
  end

  def can_ignore_children?(field)
    !field.required? && field.structure.any? { |_k, v| v.required? }
  end

  def format_target(value, units)
    FormatUnit.format(units, value, :html, false, true).html_safe
  end

  def progress_as_percent(completed, total)
    return unless (completed.is_a? Numeric) && (total.is_a? Numeric)
    return unless total > 0

    percent = [100, (100 * completed.to_f / total.to_f)].min
    percent.round.to_s + ' %'
  end

  def weekly_alert_utm_parameters
    email_utm_parameters(source: 'weekly-alert', campaign: 'alerts')
  end

  def targets_utm_parameters(source: 'weekly-alert')
    email_utm_parameters(source: source, campaign: 'targets')
  end

  def email_utm_parameters(source:, campaign:)
    {
      utm_source: source,
      utm_medium: 'email',
      utm_campaign: campaign
    }
  end

  def file_type_icon(type)
    icon = if type.match?(/spreadsheet/)
             fa_icon('file-excel')
           elsif type.match?(/word/)
             fa_icon('file-word')
           else
             fa_icon('file-download')
           end
    icon.html_safe
  end

  def calendar_event_status(calendar_event)
    calendar_event.based_on ? 'inherited' : ''
  end

  def current_locale?(locale)
    locale.to_s == I18n.locale.to_s
  end

  def path_with_locale(preview_url, locale)
    preview_url += if preview_url.include?('?')
                     '&'
                   else
                     '?'
                   end
    preview_url + "locale=#{locale}"
  end

  def i18n_key_from(str)
    str.gsub('+', ' And ').delete(' ').underscore
  end

  def redirect_back_path(params)
    params[:redirect_back].presence || request.fullpath
  end

  def redirect_back_url(params)
    params[:redirect_back].presence || request.referer
  end

  def redirect_back_tag(params)
    tag.input type: 'hidden', name: :redirect_back, value: redirect_back_url(params)
  end

  def redirect_back_params(params)
    { redirect_back: redirect_back_url(params) }
  end

  def dashboard_message_icon(messageable)
    who = messageable.is_a?(SchoolGroup) ? 'schools in this group' : 'school'

    if messageable.dashboard_message
      title = 'Dashboard message is shown for '
      title += who
      tag.span class: 'badge text-bg-info', data: { toggle: 'tooltip', bs_toggle: 'tooltip' },
               title: "#{title}: #{messageable.dashboard_message.message}" do
        fa_icon(:info)
      end
    else
      title = 'Dashboard message is not set for '
      title += who
      tag.span class: 'badge bg-grey-light', title: title.to_s do
        fa_icon(:info)
      end
    end
  end

  def toggler
    (fa_icon('chevron-up', class: 'fa-fw') + fa_icon('chevron-down', class: 'fa-fw')).html_safe
  end

  def text_with_icon(text, icon, **)
    (icon ? "#{fa_icon(icon, **)} #{text}" : text).html_safe
  end

  def school_name_group(school)
    if school.school_group_name
      "#{school.name} (#{school.school_group_name})"
    else
      school.name
    end
  end

  def user_school_role(user)
    user.staff_role ? user.staff_role.title : user.role.humanize
  end

  def recommendations_scope_for(task_type)
    { action: :adult, activity: :pupil }[task_type]
  end

  def live_data_path
    ActivityCategory.live_data.any? ? activity_category_path(ActivityCategory.live_data.last) : activity_categories_path
  end

  # Round down to nearest hundred
  def marketing_school_count
    (School.visible.count / 100) * 100
  end

  # Round down to nearest 10
  def marketing_activity_count
    round_down_to_nearest_ten(ActivityType.active_and_not_custom.count)
  end

  # Round down to nearest 10
  def marketing_action_count
    round_down_to_nearest_ten(InterventionType.active_and_not_custom.count)
  end

  def marketing_mat_count
    round_down_to_nearest_ten(SchoolGroup.multi_academy_trust.with_active_schools.count)
  end

  def round_down_to_nearest_ten(val)
    (val / 10) * 10
  end

  def admin_only(path, to: 'Edit', tag: nil, classes: nil)
    return unless current_user&.admin?

    link = link_to to, path,
                   class: classes,
                   data: { bs_toggle: 'tooltip', toggle: 'tooltip', bs_placement: 'right', placement: 'right' },
                   title: 'Admin Only'
    tag ? content_tag(tag, link) : link
  end

  def admin_link(path, to: 'Link', tag: nil, classes: nil)
    admin_only(path, to: to, tag: tag, classes: classes || 'badge text-bg-light fw-normal')
  end

  def admin_button(path, to: 'Edit', tag: nil, classes: nil)
    admin_only(path, to: to, tag: tag, classes: classes || 'btn btn-default btn-xs')
  end

  def email_with_wbr(email)
    email.gsub(/@/, '@<wbr>').html_safe
  end

  def label_with_wbr(label)
    return '' unless label.present?

    label.gsub(%r{/}, '/<wbr>').html_safe
  end

  def recording_path(recording)
    if recording.is_a?(Activity)
      school_activity_path(recording.school, recording)
    elsif recording.is_a?(Observation) && recording.observation_type == 'intervention'
      school_intervention_path(recording.school, recording)
    else
      raise StandardError, 'Unsupported recording type'
    end
  end

  def home_class
    return '' unless controller_name == 'home'

    %w[index show].include?(action_name) ? ' home' : ' home-page'
  end

  def admin_user_label(school_group)
    name = school_group.default_issues_admin_user == current_user ? 'You' : school_group.default_issues_admin_user.display_name
    "Admin • #{name}"
  end

  def schools_count
    number_with_delimiter(School.active.visible.count)
  end

  # 'wide': container-fluid
  # 'normal': or not specified: container
  # 'none' or anything else: no container class
  def container_class
    return 'container' if !content_for?(:container_size) || content_for(:container_size) == 'normal'

    content_for(:container_size) == 'wide' ? 'container-fluid' : ''
  end

  def label_count(label, count)
    "#{label} #{content_tag(:span, count, class: %w[badge text-bg-secondary])}".html_safe
  end

  def collection_from_enum(enum)
    enum.transform_keys(&:humanize).sort.to_h
  end

  def bootstrap_version
    Current.bs5 ? 5 : 4
  end

  def bootstrap_path(path = '')
    Current.bs5 ? path : "bootstrap4/#{path}"
  end

  # Helper for the impact report pages, passes a scope to the I18n.t API based on
  # our naming convention and page keys. Will only work on impact report pages
  # content, e.g school_groups.impact.*
  def impact_t(key, **vars)
    I18n.t(key, **vars, scope: %i[school_groups impact]).html_safe
  end

  def entity_icon_name(entity)
    return '' if entity.nil?

    klass = entity.is_a?(Class) ? entity : entity.class

    return 'users'    if klass == SchoolGroup
    return 'school'   if klass == School
    return 'download' if klass == DataSource

    ''
  end

  def entity_icon(entity)
    icon_name = entity_icon_name(entity)
    fa_icon(icon_name)
  end
end
