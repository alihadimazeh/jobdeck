# Turn off CSS transitions and animations in system specs. Popovers grow into place over 0.2s
# (daisyUI's `.dropdown[popover]`), and a click sent mid-animation can miss its button and
# land outside the popover, which light-dismisses it instead of submitting. That failed
# dashboard_ui_spec.rb's "empty state once the last overdue follow-up is rescheduled" once on CI.
Capybara.disable_animation = true
