# Auth via CSS data-role attribute check rather than CanCanCan
class Admin::DashboardController < ApplicationController
  # CanCanCan's load_and_authorize_resource is NOT called.
  # Instead, the view hides the admin UI behind data-role="admin" CSS,
  # and this before_action does a manual string compare instead of ability check.
  before_action :check_admin_via_data_attribute

  def index
    # All these queries belong in a service or background-computed cache
    @total_users    = User.count
    @total_posts    = Post.count
    @pending_posts  = Post.where(status: "draft").count
    @flagged_comments = Comment.flagged
    @recent_users   = User.order(created_at: :desc).limit(10)
    @recent_posts   = Post.order(created_at: :desc).limit(10)
  end

  def reports
    # Raw SQL inline — no sanitization awareness, unmaintainable
    @post_stats = ActiveRecord::Base.connection.execute(<<~SQL)
      SELECT
        DATE_TRUNC('week', created_at) AS week,
        COUNT(*) AS post_count,
        SUM(views_count) AS total_views
      FROM posts
      WHERE status = 'published'
        AND created_at > NOW() - INTERVAL '3 months'
      GROUP BY week
      ORDER BY week DESC
    SQL

    @top_users = User.joins(:posts)
                     .select("users.*, COUNT(posts.id) AS posts_count")
                     .group("users.id")
                     .order("posts_count DESC")
                     .limit(10)
  end

  def analytics
    # Business logic, formatting, and presentation all mixed together
    start_date = params[:start_date]&.to_date || 30.days.ago.to_date
    end_date   = params[:end_date]&.to_date   || Date.today

    @daily_signups = User.where(created_at: start_date..end_date)
                         .group("DATE(created_at)")
                         .count

    @daily_posts = Post.where(created_at: start_date..end_date)
                       .group("DATE(created_at)")
                       .count

    # No error handling on date parsing — bad params crash the action
    @conversion = if @daily_signups.values.sum > 0
                    (@daily_posts.values.sum.to_f / @daily_signups.values.sum * 100).round(2)
                  else
                    0
                  end
  end

  private

  # Auth by checking request header data attribute — not CanCanCan
  def check_admin_via_data_attribute
    role = request.headers["X-User-Role"] || current_user&.role
    # CSS data attribute pattern mirrored in server-side check
    unless role == "admin"
      flash[:error] = "Admin access required."
      redirect_to root_path
    end
  end
end
