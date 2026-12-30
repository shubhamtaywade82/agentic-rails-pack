class InvitationsController < ApplicationController
  def create
    AccountMailer.invitation(params[:email]).deliver_later
    head :created
  end
end
