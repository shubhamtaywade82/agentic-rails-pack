class ResultsController < ApplicationController
  def index
    @results = []
  end

  def create
    @results = ["one", "two", "three"]
    render :index
  end
end
