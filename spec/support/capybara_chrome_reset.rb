require "capybara/selenium/driver"

# Capybara 3.40.0 (the latest release) ends every Chrome reset with
# Storage.clearDataForOrigin(origin: "*"). Chrome 158 rejects the wildcard ("* is not a valid
# URL"), so every system spec errored in Capybara's after hook. Clear cookies with
# Network.clearBrowserCookies (what Capybara's own delete_all_cookies uses) and local storage for
# the app's one origin instead. Delete this once a Capybara release stops sending "*".
module CapybaraChromeResetWithoutWildcard
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    return unless params[:storageTypes].to_s.include?("local_storage")

    origin = Capybara.current_session.server&.base_url
    super(cmd, params.merge(origin: origin, storageTypes: "local_storage")) if origin
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetWithoutWildcard)
