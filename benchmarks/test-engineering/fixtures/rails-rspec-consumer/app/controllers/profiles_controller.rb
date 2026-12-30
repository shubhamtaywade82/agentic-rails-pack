class ProfilesController < ApplicationController
  def edit
    @user = User.find_by(id: params[:id]) || User.first || User.create!
  end

  def update
    user = User.find_by(id: params[:id]) || User.first || User.create!
    user.avatar.attach(params.dig(:profile, :avatar)) if params[:profile]
    redirect_to root_path
  end
end
