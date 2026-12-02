require "rails_helper"

RSpec.describe AppointmentsController, type: :controller do
  describe "GET #index" do
    let(:user) { User.create!(name: "Test User", email: "test@example.com") }
    let(:professional) { Professional.create!(name: "Test Professional", email: "test_professional@example.com") }
    let(:appointment) { Appointment.create!(start_at: Time.now + 1.hour, end_at: Time.now + 2.hour, user: user, professional: professional) }

    before { appointment }

    it "returns a successful response" do
      get :index
      expect(response).to be_successful
      expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.all.order(:start_at).to_json))
    end

    describe "with filters" do
      it "returns filtered appointments" do
        get :index, params: { filter: { professional_id: professional.id } }
        expect(JSON.parse(response.body)["data"]).to eq(JSON.parse(Appointment.where(professional_id: professional.id).order(:start_at).to_json))
      end
    end

    describe "with pagination" do
      it "returns paginated appointments" do
        get :index, params: { page: 1, items: 1 }
        expect(JSON.parse(response.body)["data"].length).to eq(1)
        expect(JSON.parse(response.body)["pagination"]).to include("page" => 1, "count" => 1)
      end
    end
  end

  describe "POST #create" do
    let(:user) { User.create!(name: "Test User", email: "test@example.com") }
    let(:professional) { Professional.create!(name: "Test Professional", email: "test_professional@example.com") }
    let(:valid_attributes) { { start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user_id: user.id, professional_id: professional.id } }

    it "creates a new appointment" do
      post :create, params: { appointment: valid_attributes }
      expect(response).to have_http_status(:created)

      parsed_time = Time.zone.parse(JSON.parse(response.body)["start_at"])
      expect(parsed_time).to be_within(1.second).of(valid_attributes[:start_at])
      expect(JSON.parse(response.body)["user_id"]).to eq(valid_attributes[:user_id])
      expect(JSON.parse(response.body)["professional_id"]).to eq(valid_attributes[:professional_id])
    end

    describe "with invalid parameters" do
      it "returns an unprocessable entity status" do
        post :create, params: { appointment: { start_at: "", end_at: "", user_id: nil, professional_id: nil } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["end_at"]).to include("can't be blank")
        expect(JSON.parse(response.body)["start_at"]).to include("can't be blank")
        expect(JSON.parse(response.body)["end_at"]).to include("can't be blank")
        expect(JSON.parse(response.body)["user_id"]).to include("can't be blank")
        expect(JSON.parse(response.body)["professional_id"]).to include("can't be blank")
      end
    end

    describe "with a start_at in the past" do
      it "returns an unprocessable entity status" do
        post :create, params: { appointment: { start_at: Time.now - 1.day, end_at: Time.now - 1.hour, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["start_at"]).to include("can't be in the past") if JSON.parse(response.body)["start_at"]
        expect(JSON.parse(response.body)["end_at"]).to include("can't be before start time") if JSON.parse(response.body)["end_at"]
      end
    end

    describe "with an end_at before start_at" do
      it "returns an unprocessable entity status" do
        post :create, params: { appointment: { start_at: Time.now + 1.hour, end_at: Time.now, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["end_at"]).to include("can't be before start time") if JSON.parse(response.body)["end_at"]
      end
    end

    describe "with invalid blocked time slot" do
      it "returns an unprocessable entity status" do
        post :create, params: { appointment: { start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user_id: user.id, professional_id: professional.id } }
        post :create, params: { appointment: { start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["base"]).to include("The professional is not available during this time slot")
      end
    end

    describe "with valid blocked time slot" do
      let!(:appointment) { Appointment.create!(start_at: Time.now + 3.hours, end_at: (Time.now + 4.hours).floor, user: user, professional: professional) }
      it "returns a created status" do
        post :create, params: { appointment: { start_at: appointment.end_at, end_at: appointment.end_at + 1.hour, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:created)
      end
    end

    describe "allow user to book in cancelled free slot" do
      let!(:appointment) { Appointment.create!(start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user: user, professional: professional, status: "cancelled") }
      it "returns a created status" do
        post :create, params: { appointment: { start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user_id: user.id, professional_id: professional.id } }
        expect(response).to have_http_status(:created)
      end
    end
  end

  describe "GET #show" do
    let(:user) { User.create!(name: "Test User", email: "test@example.com") }
    let(:professional) { Professional.create!(name: "Test Professional", email: "test_professional@example.com") }
    let(:appointment) { Appointment.create!(start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user: user, professional: professional) }

    it "returns the requested appointment" do
      get :show, params: { id: appointment.id }
      expect(response).to be_successful
      expect(JSON.parse(response.body)).to eq(JSON.parse(appointment.to_json))
    end

    describe "with a non-existent appointment" do
      it "returns a not found status" do
        get :show, params: { id: "non-existent-id" }
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH #cancel" do
    let(:user) { User.create!(name: "Test User", email: "test@example.com") }
    let(:professional) { Professional.create!(name: "Test Professional", email: "test_professional@example.com") }
    let(:appointment) { Appointment.create!(start_at: Time.now + 1.hour, end_at: Time.now + 2.hours, user: user, professional: professional) }

    it "cancels the appointment" do
      patch :cancel, params: { id: appointment.id }
      expect(response).to have_http_status(:no_content)
      expect(appointment.reload.status).to eq("cancelled")
    end

    describe "with a non-existent appointment" do
      it "returns a not found status" do
        patch :cancel, params: { id: "non-existent-id" }
        expect(response).to have_http_status(:not_found)
      end
    end

    describe "cancelling an already cancelled appointment" do
      it "returns an unprocessable entity status" do
        appointment.update(status: :cancelled)
        patch :cancel, params: { id: appointment.id }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end
end
