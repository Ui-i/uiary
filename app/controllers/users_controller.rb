class UsersController < ApplicationController
  before_action :authenticate_user!

  def show
    @user = User.find(params[:id])
    @tags = current_user.tags
  end

  # タグ追加
  def create_tag
    @tag = current_user.tags.build(name: params[:tag])

    if @tag.save
      redirect_to user_path(current_user.id),
                  notice: "タグを追加しました"
    else
      redirect_to user_path(current_user.id),
                  alert: "タグを追加できませんでした"
    end
  end

  # タグ削除
  def destroy_tag
    @tag = current_user.tags.find(params[:tag_id])
    @tag.destroy

    redirect_to user_path(current_user.id),
                notice: "タグを削除しました"
  end
end