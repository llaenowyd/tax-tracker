class IncomeSourcesController < ApplicationController
  before_action :set_income_source, only: [:show, :edit, :update, :destroy]

  def index
    @income_sources = IncomeSource.all.order(:name)
  end

  def show
    @all_events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a
    @source_events = @all_events.select { |e| e.source == @income_source.name }.sort_by(&:date)
    @estimation = @income_source.yearly_estimation(@all_events, year: 2026)
  end

  def new
    @income_source = IncomeSource.new
  end

  def create
    @income_source = IncomeSource.new(income_source_params)
    if @income_source.save
      redirect_to income_sources_path, notice: "Income source successfully created!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    # Name is the primary key and cannot be updated.
    # We explicitly exclude :name from update parameters.
    if @income_source.update(income_source_params.except(:name))
      redirect_to income_sources_path, notice: "Income source successfully updated!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @income_source.destroy
    redirect_to income_sources_path, notice: "Income source successfully deleted!"
  end

  private

  def set_income_source
    begin
      decoded_id = Base64.urlsafe_decode64(params[:id])
      @income_source = IncomeSource.find(decoded_id)
    rescue ArgumentError, ActiveRecord::RecordNotFound
      @income_source = IncomeSource.find(params[:id])
    end
  end

  def income_source_params
    params.require(:income_source).permit(:name, :periodicity, :start_date, :end_date)
  end
end
