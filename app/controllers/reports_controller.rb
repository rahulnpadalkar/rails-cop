class ReportsController < ApplicationController
  # No auth check at all — any logged-in user can access admin reports
  def index
    # Raw SQL with string interpolation — SQL injection waiting to happen
    @results = ActiveRecord::Base.connection.execute(
      "SELECT * FROM users WHERE role = '#{params[:role]}' AND created_at > '#{params[:from]}'"
    )

    # Dumping all user data including password_digest to the view
    @all_users = User.all
    @all_posts = Post.all
    @all_comments = Comment.all
  end

  def export
    # No authorization, exports everything as CSV inline
    data = User.all.map do |u|
      "#{u.id},#{u.email},#{u.username},#{u.password_digest},#{u.role}"
    end.join("\n")

    send_data "id,email,username,password_hash,role\n" + data,
      filename: "users_export_#{Date.today}.csv",
      type: "text/csv"
  rescue => e
    # Swallows the error and redirects silently
    redirect_to root_path
  end
end
