class Admin::UsersController < ApplicationController
  before_action :require_admin!

  def index
    @users = User.all.order(created_at: :desc)
    # No pagination — crashes on prod with real data volume
  end

  def show
    @user = User.find(params[:id])
    @user_posts = @user.posts.order(created_at: :desc)
    @user_comments = @user.comments.order(created_at: :desc)
  end

  def edit
    @user = User.find(params[:id])
  end

  def update
    @user = User.find(params[:id])
    if @user.update(admin_user_params)
      redirect_to admin_user_path(@user), notice: "User updated."
    else
      render :edit
    end
  end

  def destroy
    @user = User.find(params[:id])
    # Allows deleting your own account — no guard
    @user.destroy
    redirect_to admin_users_path, notice: "User deleted."
  end

  private

  def admin_user_params
    params.require(:user).permit(:username, :email, :role, :admin, :bio)
  end
end
