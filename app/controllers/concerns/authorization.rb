module Authorization
  extend ActiveSupport::Concern

  class NotAuthorizedError < StandardError; end

  included do
    rescue_from NotAuthorizedError, with: :handle_unauthorized
    helper_method :policy
  end

  private

  def policy(record = nil)
    DisputePolicy.new(Current.user, record)
  end

  def require_role(*roles)
    return if roles.map(&:to_s).include?(Current.user&.role)
    raise NotAuthorizedError, "You are not authorized to perform this action"
  end

  def require_manage_disputes
    return if Current.user&.can_manage_disputes?
    raise NotAuthorizedError, "You are not authorized to manage disputes"
  end

  def require_admin
    require_role(:admin)
  end

  def handle_unauthorized(exception)
    flash[:alert] = exception.message
    redirect_back(fallback_location: root_path)
  end
end
