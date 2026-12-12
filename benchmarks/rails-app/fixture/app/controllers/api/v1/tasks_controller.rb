module Api
  module V1
    class TasksController < ApplicationController
      def index
        tasks = Project.find(params[:project_id]).tasks.order(:id)
        render json: tasks.as_json(only: %i[id title done])
      end
    end
  end
end
