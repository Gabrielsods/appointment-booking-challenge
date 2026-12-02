require "rails_helper"

RSpec.describe "Appointments API", type: :request do
  let(:user) { User.create!(name: "Test User", email: "test@example.com") }
  let(:professional) { Professional.create!(name: "Test Professional", email: "test_professional@example.com") }
  let(:appointment) { Appointment.create!(starts_at: (Time.current + 1.hour).floor, ends_at: (Time.current + 2.hours).floor, user: user, professional: professional) }

  describe "GET /appointments" do
    before { appointment }

    it "returns appointments ordered by start time" do
      get appointments_path
      expect(response).to be_successful
      expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.all.order(:starts_at).to_json))
    end

    describe "with filters" do
      describe "with a professional filter" do
        it "returns appointments for the specified professional" do
          get appointments_path, params: { filter: { professional_id: professional.id } }
          expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.where(professional_id: professional.id).order(:starts_at).to_json))
        end
      end

      describe "with a user filter" do
        it "returns appointments for the specified user" do
          get appointments_path, params: { filter: { user_id: user.id } }
          expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.where(user_id: user.id).order(:starts_at).to_json))
        end
      end

      describe "with both professional and user filters" do
        it "returns appointments that match both filters" do
          get appointments_path, params: { filter: { professional_id: professional.id, user_id: user.id } }
          expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.where(professional_id: professional.id, user_id: user.id).order(:starts_at).to_json))
        end
      end

      describe "without filters" do
        it "returns appointments without filtering" do
          get appointments_path
          expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.all.order(:starts_at).to_json))
        end
      end
    end

    describe "with pagination" do
      it "returns the first page with pagination metadata" do
        get appointments_path, params: { page: 1, items: 1 }
        expect(JSON.parse(response.body)["data"].length).to eq(1)
        expect(JSON.parse(response.body)["pagination"]).to include("page" => 1, "count" => 1)
      end
    end
  end

  describe "POST /appointments" do
    include ActiveSupport::Testing::TimeHelpers

    around do |example|
      travel_to(Time.zone.local(2026, 12, 5, 10, 0, 0)) do
        example.run
      end
    end

    let(:valid_attributes) { { starts_at: Time.current + 1.hour, ends_at: Time.current + 2.hours, user_id: user.id, professional_id: professional.id } }

    it "creates a new appointment" do
      post appointments_path, params: { appointment: valid_attributes }
      expect(response).to have_http_status(:created)

      parsed_time = Time.zone.parse(JSON.parse(response.body)["starts_at"])
      expect(parsed_time).to be_within(1.second).of(valid_attributes[:starts_at])
      expect(JSON.parse(response.body)["user_id"]).to eq(valid_attributes[:user_id])
      expect(JSON.parse(response.body)["professional_id"]).to eq(valid_attributes[:professional_id])
    end

    describe "when required fields are blank" do
      it "returns HTTP 422 with validation errors" do
        post appointments_path, params: { appointment: { starts_at: "", ends_at: "", user_id: nil, professional_id: nil } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["ends_at"]).to include("can't be blank")
        expect(JSON.parse(response.body)["starts_at"]).to include("can't be blank")
        expect(JSON.parse(response.body)["ends_at"]).to include("can't be blank")
        expect(JSON.parse(response.body)["user_id"]).to include("can't be blank")
        expect(JSON.parse(response.body)["professional_id"]).to include("can't be blank")
      end
    end

    describe "when the start time is in the past" do
      it "returns HTTP 422" do
        post appointments_path, params: { appointment: { starts_at: Time.current - 1.day, ends_at: Time.current - 1.hour, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["starts_at"]).to include("can't be in the past") if JSON.parse(response.body)["starts_at"]
        expect(JSON.parse(response.body)["ends_at"]).to include("can't be before start time") if JSON.parse(response.body)["ends_at"]
      end
    end

    describe "when the end time is before the start time" do
      it "returns HTTP 422" do
        post appointments_path, params: { appointment: { starts_at: Time.current + 1.hour, ends_at: Time.current, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["ends_at"]).to include("can't be before start time") if JSON.parse(response.body)["ends_at"]
      end
    end

    describe "when the professional already has a booking for the same time slot" do
      it "returns HTTP 422 with an availability error" do
        post appointments_path, params: { appointment: { starts_at: Time.current + 1.hour, ends_at: Time.current + 2.hours, user_id: user.id, professional_id: professional.id } }
        post appointments_path, params: { appointment: { starts_at: Time.current + 1.hour, ends_at: Time.current + 2.hours, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["base"]).to include("The professional is not available during this time slot")
      end
    end

    describe "when the requested start time matches the existing appointment's end time" do
      before { appointment }
      it "returns HTTP 201 Created" do
        post appointments_path, params: { appointment: { starts_at: appointment.ends_at, ends_at: appointment.ends_at + 1.hour, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:created)
      end
    end

    describe "when the requested time slot was freed by a cancellation" do
      before do
        appointment.update!(status: "cancelled")
      end
      it "returns HTTP 201 Created" do
        post appointments_path, params: { appointment: { starts_at: appointment.starts_at, ends_at: appointment.ends_at, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:created)
      end
    end

    describe "when the same user requests the same time slot with a different professional" do
      it "returns HTTP 422" do
        other_professional = Professional.create(name: "Other Professional", email: "other@example.com")

        post appointments_path, params: { appointment: { starts_at: appointment.starts_at, ends_at: appointment.ends_at, user_id: user.id, professional_id: other_professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when a different user requests the same time slot with the same professional" do
      it "returns HTTP 422" do
        other_user = User.create(name: "Other User", email: "other@example.com")

        post appointments_path, params: { appointment: { starts_at: appointment.starts_at, ends_at: appointment.ends_at, user_id: other_user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when the requested appointment starts after the existing appointment ends" do
      it "returns HTTP 201 Created" do
        post appointments_path, params: { appointment: { starts_at: appointment.ends_at + 1.hour, ends_at: appointment.ends_at + 2.hours, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:created)
      end
    end
  end

  describe "GET /appointments/:id" do
    before { appointment }

    it "returns the requested appointment" do
      get appointment_path(appointment.id)
      expect(response).to be_successful
      expect(JSON.parse(response.body)).to eq(JSON.parse(appointment.to_json))
    end

    describe "when the appointment does not exist" do
      it "returns HTTP 404 Not Found" do
        get appointment_path("non-existent-id")
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /appointments/:id/cancel" do
    before { appointment }

    it "cancels the appointment" do
      patch cancel_appointment_path(appointment.id)
      expect(response).to have_http_status(:no_content)
      expect(appointment.reload.status).to eq("cancelled")
    end

    describe "when the appointment does not exist" do
      it "returns HTTP 404 Not Found" do
        patch cancel_appointment_path("non-existent-id")
        expect(response).to have_http_status(:not_found)
      end
    end

    describe "when the appointment is already cancelled" do
      it "returns HTTP 422" do
        appointment.update(status: :cancelled)
        patch cancel_appointment_path(appointment.id)
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end
end
