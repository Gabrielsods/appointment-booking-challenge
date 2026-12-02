class AppointmentsController < ApplicationController
  def index
    @pagy, @appointments = pagy(filtered_appointments(appointments_filter_params).order(:start_at), items: 10)
    render json: { data: @appointments, pagination: @pagy.data_hash }
  end

  def create
    @appointment = Appointment.new(appointment_params)
    if @appointment.save
      render json: @appointment, status: :created
    else
      render json: @appointment.errors, status: :unprocessable_entity
    end
  end

  def show
    begin

    @appointment = Appointment.find(params[:id])
    render json: @appointment

    rescue ActiveRecord::RecordNotFound
      render json: { error: "Appointment not found" }, status: :not_found
    end
  end

  def cancel
    begin
    @appointment = Appointment.find(params[:id])

    if @appointment.scheduled? && @appointment.update(status: "cancelled")
      render json: @appointment, status: :no_content
    else
      render json: @appointment.errors, status: :unprocessable_entity
    end

    rescue ActiveRecord::RecordNotFound
      render json: { error: "Appointment not found" }, status: :not_found
    end
  end

  private

  def appointment_params
    params.require(:appointment).permit(:start_at, :end_at, :user_id, :professional_id)
  end

  def appointments_filter_params
    params.fetch(:filter, {}).permit(:professional_id, :user_id, :start_at, :end_at, :status)
  end

  def filtered_appointments(filter)
    appointments = Appointment.all
    if filter[:professional_id].present?
      appointments = appointments.where(professional_id: filter[:professional_id])
    end
    if filter[:user_id].present?
      appointments = appointments.where(user_id: filter[:user_id])
    end
    if filter[:status].present?
      appointments = appointments.where(status: filter[:status])
    end
    appointments
  end
end
