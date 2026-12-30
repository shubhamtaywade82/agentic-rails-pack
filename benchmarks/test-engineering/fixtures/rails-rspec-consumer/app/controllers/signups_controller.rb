class SignupsController < ApplicationController
  def new
    @email = ""
  end

  def create
    @email = params[:email]
    @error = "Email address is invalid" if @email.blank? || !@email.include?("@")
    render :new
  end
end
