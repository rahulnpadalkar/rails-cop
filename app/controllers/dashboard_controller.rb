class DashboardController < ApplicationController
  def index
    @user = current_user
    # All queries inline — no service, no caching
    @my_posts    = current_user.posts.order(created_at: :desc).limit(5)
    @my_drafts   = current_user.posts.where(status: "draft").count
    @my_comments = current_user.comments.order(created_at: :desc).limit(5)

    # Inline business rule: redirect if banned — but doesn't use CanCanCan
    if current_user.role == "banned"
      flash[:error] = "Your account has been suspended."
      sign_out current_user
      redirect_to root_path and return
    end

    # Stats computed inline — no caching, N+1 risk
    @stats = {
      total_views:   current_user.posts.sum(:views_count),
      total_posts:   current_user.posts.count,
      published:     current_user.posts.published.count,
      total_comments: current_user.comments.count
    }
  rescue => e
    # Overly broad rescue — hides real errors in development
    flash[:alert] = "Could not load dashboard."
    redirect_to root_path
  end
end
