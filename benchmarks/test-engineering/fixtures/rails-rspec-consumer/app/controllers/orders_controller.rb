class OrdersController < ApplicationController
  def index
    render plain: "ok"
  end

  def create
    render plain: "created", status: :created
  end
end
