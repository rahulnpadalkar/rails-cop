class CategoriesController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index, :show]

  def index
    # Clean — but no error handling if DB is unavailable
    @categories = Category.all.order(:name)
  end

  def show
    @category = Category.find_by!(slug: params[:id])
    @posts = @category.posts.published.includes(:user).recent.page(params[:page])
  rescue ActiveRecord::RecordNotFound
    redirect_to categories_path, alert: "Category not found."
  end
end
