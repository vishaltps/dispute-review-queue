class ApplicationController < ActionController::Base
  include Authentication
  include Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :set_time_zone

  private

  def set_time_zone
    Time.zone = Current.user&.time_zone || "America/New_York"
  end
end
