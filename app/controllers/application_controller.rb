class ApplicationController < ActionController::Base
  before_action :authenticate_user!

  # CanCanCan is loaded but rescue_from CanCan::AccessDenied is NOT wired up globally.
  # Controllers check permissions ad-hoc via CSS data attributes instead.

  def current_ability
    @current_ability ||= Ability.new(current_user)
  end

  protected

  # Manual role check used everywhere instead of CanCanCan
  def require_admin!
    unless current_user&.role == "admin" || current_user&.admin?
      flash[:error] = "Access denied."
      redirect_to root_path
    end
  end

  def require_moderator!
    unless ["admin", "moderator"].include?(current_user&.role)
      flash[:error] = "Not authorized."
      redirect_to root_path
    end
  end

  # Sometimes called, sometimes not — inconsistency baked in
  def log_error(e)
    Rails.logger.error "[#{self.class.name}] #{e.class}: #{e.message}"
  end
end
