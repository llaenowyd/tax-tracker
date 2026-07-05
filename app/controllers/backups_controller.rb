class BackupsController < ApplicationController
  def show
    send_data JSON.pretty_generate(EntityRegistry.save), filename: "tax-tracker-data-#{Date.today}.json", type: "application/json"
  end

  def create
    if params[:file].blank?
      redirect_back fallback_location: dashboard_path, alert: "Please select a JSON file to import."
      return
    end

    ActiveRecord::Base.transaction do
      file_content = params[:file].read
      json_data = JSON.parse(file_content)
      EntityRegistry.load(json_data)
    end

    redirect_back fallback_location: dashboard_path, notice: "Data successfully imported and restored!"
  rescue => e
    redirect_back fallback_location: dashboard_path, alert: "Error importing file: #{e.message}"
  end
end
