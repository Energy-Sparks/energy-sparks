# Working on energy-sparks

Read this before making changes to the repository. It records shared conventions and codebase
knowledge for everyone working on energy-sparks so they do not have to be rediscovered each time.

---

## The workspace

- **Use a git worktree** for branch work rather than switching branches in the main checkout. A
  worktree shares `.git` and the Postgres database with the main checkout - no bundle reinstall,
  no data copy - and it runs the overcommit hooks normally.

  ```bash
  git worktree add -b <branch> ../energy-sparks-worktrees/<name> origin/master
  ```

- Symlink the environment file into a new worktree:

  ```bash
  ln -s <main-checkout>/.env <worktree>/.env
  ```

  Symlink `node_modules` too, but only if a spec or asset step actually needs it.

## Keeping notes and work logs

Every piece of work keeps a plan and work log, but keep them **outside the repository** (for
example in a sibling directory) - don't commit logs or scratch notes. They are personal working
notes rather than project code, so keeping them outside keeps commits and diffs clean and stops
branch switches, worktree removal or `git clean` from deleting them. If you don't know where the
developer keeps them, ask before starting.

- Record the goal, constraints and open questions before starting.
- Keep an append-only log of what was requested, what was done, what was found (with evidence)
  and what was decided.
- Update the plan when it changes.
- Record the outcome and verification before moving on.
- Ask before switching to another branch or pushing.

## Assets and SCSS

- Stylesheets are compiled by **dartsass-rails** into `app/assets/builds/` (gitignored). **Run
  `bundle exec rails dartsass:build` in a new worktree, and again after any SCSS change** - without
  it every spec that renders a page fails with a Sass error.
- The app uses Dart Sass syntax (`@use`); libsass/sassc cannot parse it. `gem 'sassc', path: 'sassc'`
  in the Gemfile is a deliberate dummy stub to satisfy `font-awesome-sass` - don't try to fix it.

## Bootstrap 4 and Bootstrap 5 run side by side

There are **two complete asset pipelines**, selected per request by `Current.bs5`:

| | CSS | JS |
|---|---|---|
| BS4 (site-wide default) | `bootstrap4/application.scss` (includes the bridge) | `bootstrap4/application_assets.js` -> vendored BS4 bundle |
| BS5 (default on 23 controllers) | `application.scss` -> `bootstrap` gem 5.3.8 | `application_assets.js` -> bootstrap 5.3 gem + popper |

`app/controllers/application_controller.rb`:

- **`enable_bootstrap5`** sets `Current.bs5 = true` on **23 controllers** (24 files including the
  definition), so **BS5 is the default on those controllers**; the rest of the site uses BS4.
  Asserted by `spec/system/bootstrap_spec.rb:89`.
- The Flipper feature `:bootstrap_switcher` (off site-wide) exposes a front-end badge for previewing
  a page in either BS4 or BS5 - it is only for visually checking changes in both versions.

Rules to keep in mind:

- **Data attributes are behavioural, not cosmetic.** BS4's jQuery plugins read
  `data-toggle` / `data-target` / `data-dismiss`; BS5 reads `data-bs-toggle` / `data-bs-target` /
  `data-bs-dismiss`. Neither reads the other's spelling. The bridge file only covers *class*
  names - it cannot bridge attributes.
- **Code that is BS5-only needs only the BS5 `data-bs-*` attributes.** Shared code that can be
  used on either a BS4 or BS5 page (for example shared components and partials) needs **both**
  spellings: never rename a `data-*` attribute - add the `data-bs-*` twin with the same value,
  keeping the original.
- `app/assets/stylesheets/bootstrap4/_bootstrap-bridge.scss` is the list of supported BS5 class
  mappings. `.erb_lint.yml`'s `DeprecatedClasses` list is broader than the bridge - only use
  mappings the bridge actually supports.
- `data-toggle="datetimepicker"` is the **BS4-only** tempus dominus plugin
  (`bootstrap4-datetime-picker-rails`). Never add a `data-bs-toggle` twin to it.

## Icons

- Icons come from **Font Awesome 6 Free** via the `font-awesome-sass` gem: Solid, Regular and
  Brands only. Check the name exists in the free set before using it, and don't use Pro-only styles
  (light, thin, duotone) or Pro icon names - the `fal_icon` helper exists but light icons are not
  included, so don't use it.
- In views, either use the `ApplicationHelper` helpers - `fa_icon('name')` (solid),
  `far_icon('name')` (regular), `fab_icon('name')` (brands); extra classes such as `fa-2x` can be
  included in the name string - or render
  `Elements::IconComponent.new(name: 'info-circle')`.
- `Elements::IconComponent` supports `name:` (dasherized for you), `fuel_type:` (infers the icon
  and its colour, or colours a supplied `name:`), `icon_set:` (`fas`, `far`, `fab`), project font
  sizes via `size:` (`f1`–`f10`, default `f5`), `colour:`, `classes:`, `fixed_width: true` and
  `style: :circle` for an icon centred in a white circle. See its Lookbook preview for examples.

## JavaScript

There are two JavaScript stacks running side by side:

- **Write new JavaScript in vanilla JavaScript, not jQuery.** Use native DOM APIs, `fetch` and
  `addEventListener`; do not use jQuery (`$`, `$.ajax`) in new code. jQuery is legacy only.
- **Importmap ES modules (used for newer code).** Plain ES modules under `app/javascript/` are
  pinned in `config/importmap.rb`. `javascript_importmap_tags` in the shared head loads
  `application.js`; page-specific modules are loaded from a view or component with
  `javascript_import_module_tag '<module>'` (e.g. `activities/filter_form`). Put new
  page-specific behaviour in a module and load it explicitly. Scope initialisation to the page
  and guard for missing elements. No Stimulus or Turbo is installed.
- **Legacy Sprockets/jQuery bundle.** Most existing pages use `app/assets/javascripts/`, compiled
  through `application_assets.js` (BS5) and `bootstrap4/application_assets.js` (BS4) and loaded
  globally via `javascript_include_tag bootstrap_path('application_assets')`. This bundles jQuery,
  `jquery_ujs` (so `remote: true` forms/links work), Bootstrap, Highcharts, Handlebars, DataTables,
  Select2, Leaflet, moment and tempus dominus. Existing code uses `$`/`$.ajax`; some
  `transport_surveys` importmap modules still rely on the jQuery global too.
- Third-party libraries are loaded from CDNs in `shared/page/_head.html.erb` (Select2 variant
  chosen by `Current.bs5`, DataTables, js-cookie) and `shared/_leaflet.html.erb`; small one-off
  scripts and CSP-nonced inline `<script>` tags exist in some views/partials. Prefer existing
  libraries and helpers over adding new CDN scripts.
- **Prefer Bootstrap's built-in behaviour.** Use Bootstrap components, data attributes or an
  existing site pattern before writing custom JS.

## Writing components

UI is built with **ViewComponent**. Follow the Energy Sparks View Components Best Practice with
these current conventions:

### Files and namespaces

```
app/components/elements/example.rb                        # component class (Elements::Example)
app/components/elements/example/
  example.html.erb                                        # template
  example.scss                                            # styles
spec/components/elements/example_spec.rb                  # component spec
spec/components/previews/elements/example_preview.rb      # Lookbook preview (Elements::ExamplePreview)
config/locales/views/components/elements/example.yml      # English translations
```

The component class file must sit **alongside** its sidecar directory, not inside it - Rails/Zeitwerk
autoloads `example.rb` as `Example`, while `example/` holds only its template and styles. For a
top-level component those paths are simply `app/components/example.rb` and
`app/components/example/`.

- **Don't put `_component` on the end of new component names** - use `Example`, not
  `ExampleComponent` (and `ExamplePreview` for its preview). Many legacy components still have the
  suffix; leave existing names alone unless the component is being renamed anyway.
- Group components into modules/directories rather than adding to the top level. Existing groups
  include `Layout` (plus `Layout::Cards`), `Elements`, `Admin`, `Cms`, `Forms`, `Navigation`,
  `Dashboards`, `Schools`, `SchoolGroups`, `Charts`, `ImpactReports`, `Commercial`, `Scoreboards`
  and `Tasks`. Use an existing group or create a new one if it makes sense; legacy flat components
  remain at the root.
- Component SCSS is imported into `app/components/_index.scss`. That file is generated by
  `bin/rake scss:components` - do not edit it by hand; rerun the task when adding or removing a
  component stylesheet.
- English translations go under `config/locales/views/components/`, nested to match the
  component namespace where relevant (e.g.
  `config/locales/views/components/dashboards/group_savings_prompt.yml`). **Do not add new Welsh
  translations** - existing Welsh files live under `config/locales/cy/views/components/`, but new
  keys stay English until translated.
- Component JavaScript: new components use vanilla ES modules under `app/javascript/` loaded with
  `javascript_import_module_tag` (often from `before_render` using
  `view_context.content_for(:head)`), not the legacy `app/assets/javascripts/` + manifest route.

### Base class and API

- Inherit from `ApplicationComponent`. It includes `ApplicationHelper` and `LocaleHelper`, handles
  `id:`, `classes:`, `theme:`, `tooltip:` and `current_user:`, and automatically adds the
  component's own dashed class (e.g. `status-card`). Small nested helper components inside a
  component file sometimes inherit `ViewComponent::Base` directly; those must call `super()`
  themselves.
- Accept `**_kwargs` in `initialize` and call `super` so base options continue to work and new
  parameters can be added without changing subclasses. The component renders the outer element
  carrying the base `id`/`classes`; use `add_classes` / `merge_classes` and `class_names` for
  conditional classes.
- Use `validate_inclusion` / `validate_colour_variant` for option validation.
- Use ViewComponent slots (`renders_one` / `renders_many`) for composable content and
  `before_render` for default slot content. Small components can implement `call` inline; larger
  markup belongs in the sidecar `.html.erb` template, with `render?` when a component may render
  nothing.

### Previews and specs

- Previews live in `spec/components/previews/`, named to match the component namespace (e.g.
  `Elements::IconComponentPreview`, `Layout::Cards::TaskPreview`), and are viewed in Lookbook at
  `/admin/components` (admin login required). Cover at least a standard use case and optional/edge
  parameters, use Lookbook `@param` annotations for configurable options, and keep previews up to
  date whenever the component interface or behaviour changes.
- Component specs live at the mirrored path under `spec/components/`, use `type: :component` and
  `render_inline`, and use the shared examples `'an application component'` (plus
  `'a layout component'` for layout components). Assert meaningful elements, text or attributes
  with Capybara matchers rather than full HTML output. Component specs should cover most UI
  functionality (see Writing tests).

## Writing tests

Tests are written with **RSpec**. The project has specs of every kind - `spec/system`,
`spec/models`, `spec/components`, `spec/services`, `spec/helpers`, `spec/routing`,
`spec/mailers`, `spec/controllers`, `spec/classes`, `spec/jobs`, `spec/tasks` and more.

- **We no longer write new controller specs.** Use component specs for UI behaviour and system
  specs for end-to-end page behaviour instead.
- **Test at the cheapest appropriate level.** Use model, service or job specs for logic, component
  specs for most UI functionality, and a small number of system specs to verify the UX and that
  components render and work together on the page. System specs are expensive - don't use them for
  every interaction or state. A slow suite is a suite nobody runs.
- **Add `:js` only to system specs that need JavaScript.** System specs default to `rack_test`
  (fast, no browser); `:js` switches to headless Chrome and is much slower. Use `:js` specs
  sparingly as they are expensive. Browser console errors fail the spec unless it is tagged
  `:errors_expected`.
- **Keep examples independent and deterministic.** Don't rely on test order or shared mutable
  state, and avoid `sleep` - use Capybara's waiting matchers.
- **Avoid duplicating coverage, but keep the edge cases.** Before adding an example, check whether
  a cheaper model or component spec already covers the case. For each behaviour keep meaningful
  cases, edge cases, regressions and validations covered - don't remove coverage just to make the
  suite smaller.

### Gems

| Gem | What it is for |
|---|---|
| `capybara` | driving the app in a test |
| `selenium-webdriver` | the browser Capybara drives, so JavaScript runs |
| `factory_bot_rails` | test data - prefer factories over fixtures |
| `shoulda-matchers` | one-liners for validations, associations and routing |
| `show_me_the_cookies` | poking at cookies from a Capybara test |
| `rspec-json_expectations` | matching JSON responses |

Fixtures are still used, mostly where a test needs a real file or a large data set.

**Time-dependent code** is tested with Rails' own `ActiveSupport::Testing::TimeHelpers` -
`travel_to`, `travel_back`, `freeze_time`. TimeCop is not installed; do not reach for it.

### Style

Follow the **RSpec Ruby Style Guide** and **betterspecs.org**. Much of the existing suite does
not, so do not copy what you find nearby when it conflicts - write new specs the recommended way.

`rubocop` runs as an overcommit pre-commit hook, so the Rails style guide is enforced on
commit. `rubocop-rspec` and `rubocop-rspec_rails` are enabled in `.rubocop.yml`, so specs are
checked against the RSpec style guide too.

### Structure: setup, assert, teardown

| Block | What goes in it |
|---|---|
| Setup | `before`, `let`, `let!` - test data/objects, sign-in, `visit` / `render_inline` calls |
| Assert | `it` - expect statements only, ideally one, and no setup or teardown |
| Teardown | `after` |

Keep each in its own block within the surrounding `describe` / `context`.

Use `let` for lazily loaded test data/objects and `let!` when records must exist before the example
runs; use `before` for setup actions such as sign-in, `visit` / `render_inline` calls and UI
preconditions. Only define `let`s that are actually referenced in an example.

One exception: where a single assertion per `it` would mean repeating expensive setup and
teardown - system specs especially - it is fine to put several assertions in one `it` and save
the time.

**Setup includes UI precondition steps, not just data and `visit`.** Anything needed to get the
page or component into the state being tested belongs in setup, not in `it`.
That includes visiting a page, rendering a component (`render_inline`), opening a modal, hovering a
card, expanding a section, switching task type, or submitting a filter before the action being
tested. Put those action steps in a `before` block (at the appropriate `context` level), and leave
`it` to perform only the user action being tested and assert the result.

## Running specs

**Never run the whole test suite.** Run only the spec files associated with the changed files.
The full suite is a CI job, not a local step.

`spec/` mirrors `app/`, so the specs for a changed file are found by path:

| Changed | Spec |
|---|---|
| `app/views/schools/advice/base_long_term/_comparison_with_benchmark_table.html.erb` | `spec/views/schools/advice/base_long_term/comparison_with_benchmark_table_spec.rb`, plus any request or system spec that renders it |
| `app/controllers/schools_controller.rb` | `spec/controllers/schools_controller_spec.rb` |
| `app/models/school.rb` | `spec/models/school_spec.rb` |
| `app/helpers/schools_helper.rb` | `spec/helpers/schools_helper_spec.rb` |
| `app/javascript/...` or `app/assets/javascripts/...` | the request or system spec that exercises it - grep for the file name or the behaviour |

```bash
bundle exec rspec spec/views/schools/advice spec/system/schools/audits_spec.rb
```

Widen the selection only when the change is genuinely shared - a helper, a partial rendered
widely, a concern. Then include the specs that render it. If no spec obviously maps to the
change, say so rather than falling back to the full suite.

## Reviewing changes

- **Prefer Bootstrap 5 utilities/components and existing site styles.** Use theme variables
  (`$blue-dark`, `$grey-pale`, `--bs-border-color`) and project font classes (`f5`–`f10`) rather
  than custom CSS or Bootstrap's `fs-*`; only keep custom SCSS for things utilities cannot express
  (hover tints, grid templates, state transitions, `display: contents`).
- **Palette colour utilities:** `_palette.scss` generates `.bg-<colour>-<tone>` and
  `.text-<colour>-<tone>` for every palette colour (for example `bg-yellow-pale`,
  `bg-yellow-light`, `text-blue-dark`). There are no border-colour palette utilities. Use the
  utilities for static backgrounds/text; keep custom SCSS for state-dependent colours
  (hover/active/checked/collapsed), border colours, or where specificity/`!important` is needed to
  override Bootstrap/site styles.
- **Reuse before adding.** Check for an existing helper, component, translation, icon, constant,
  style or factory before creating a new one. Put new classes in the appropriate namespace (e.g.
  `app/classes/activities/`) and related CSS with the existing stylesheet.
- **Translations:** reuse existing keys (`t('...')`) instead of adding duplicates. Run
  `bundle exec i18n-tasks health` and make sure it passes - it checks missing/unused keys,
  interpolation consistency and file normalization, and CI fails if it is not clean. Do not add
  new Welsh translations - move existing keys if needed, but new keys stay English until
  translated (fallback to `en`).
- **Remove dead code when refactoring.** Check SCSS selectors against markup/JS and remove
  leftover class attributes, unused styles, selectors, dead locale keys, redundant methods and
  unused classes; everything should be in an appropriate place.
- **Keep page-specific markup out of shared partials** (e.g. no activities-only `<noscript>` in
  `shared/page/_head.html.erb`); put it in a page partial rendered from the layout's
  `content_for :head`.
- **Do not edit top-level templates without asking.** Check with the developer before changing
  layouts or shared page templates.
- **Only change files touched by the branch**; don't fix unrelated warnings or committed schema
  annotations.
- **Reviewing means reporting, not rewriting.** When asked to review, don't change code unless
  asked; report concrete findings with file:line, severity and evidence, and show the
  commands/spec output behind any verification claim.

## Git, branches and pull requests

- **Never push without being asked.** Committing is part of the work; pushing is not. Stop at a
  commit, say what is ready, and wait to be asked. This covers `git push`, `--force`, `--delete`
  and any other operation that writes to a remote.
- **Unless asked otherwise, don't open or merge pull requests.** Supply the PR title and body;
  the developer opens the PR.
- Branch names are prefixed with the Trello card number, e.g.
  `4901-use-bootstrap-5-class-names-close-button`.
- The PR body links the card as
  `Part of [4901 Use Bootstrap 5 class names](https://trello.com/c/egY5J4Gz/4901-use-bootstrap-5-class-names)`
  - **never a bare `#4901`**. It has sections for the summary, the mapping, the files changed,
  the verification, and **`## Manual QA URLs`** with full `http://localhost:3000/...` paths.
- Commit messages are **sentence case**, with **no issue references** in the message.
- Overcommit hooks run on commit: **RuboCop**, **ErbLint**, **Fasterer**, **HardTabs**,
  **I18nTasks** (`check-normalized` on locale changes), **ScssComponents**, **ScssColours**,
  **LocalPathsInGemfile**, **TrailingWhitespace**, **BundleAudit** (the rubyzip advisory is a
  pre-existing warning) and **ForbiddenBranches** (blocks direct commits to `master`). Commit-msg
  hooks check the subject is capitalised, single-line, has no trailing period and fits the width
  limit.
- `erb_lint` must be clean on the files a branch touches - and because the hook lints the whole
  file, pre-existing offences in those files have to be fixed too.

## Where things are

| | |
|---|---|
| Bootstrap 5 bridge | `app/assets/stylesheets/bootstrap4/_bootstrap-bridge.scss` |
| BS4/BS5 switch | `app/controllers/application_controller.rb` (`bootstrap_5_switcher`, `enable_bootstrap5`) |
| BS5 default assertion | `spec/system/bootstrap_spec.rb:89` |
| Dual-attribute precedent in JS | `app/assets/javascripts/table_sorting.js:59` |
