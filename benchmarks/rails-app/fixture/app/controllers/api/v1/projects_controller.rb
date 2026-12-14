module Api
  module V1
    class ProjectsController < ApplicationController
      def show
        project = Project.find(params[:id])
        render json: project.slice(:id, :name, :status)
      end
    end
  end
end
