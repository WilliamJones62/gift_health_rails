# spec/controllers/dashboard_controller_spec.rb
require 'rails_helper'

RSpec.describe DashboardController, type: :controller do

  # =====================
  # GET #file_select
  # =====================
  describe 'GET #file_select' do
    it 'returns a successful response' do
      get :file_select
      expect(response).to be_successful
    end

    it 'renders the file_select template' do
      get :file_select
      expect(response).to render_template(:file_select)
    end
  end

  # =====================
  # POST #upload
  # =====================
  describe 'POST #upload' do

    context 'when no file is selected' do
      it 'redirects to file_select path' do
        post :upload, params: { file: nil }
        expect(response).to redirect_to(dashboard_file_select_path)
      end

      it 'sets the no file selected alert' do
        post :upload, params: { file: nil }
        expect(flash[:alert]).to eq('No file selected.')
      end

      it 'does not call IncomeReportService' do
        expect(IncomeReportService).not_to receive(:new)
        post :upload, params: { file: nil }
      end
    end

    context 'when a non-text file is uploaded' do
      let(:invalid_file) do
        fixture_file_upload(
          Rails.root.join('spec', 'fixtures', 'files', 'test.pdf'),
          'application/pdf'
        )
      end

      it 'redirects to file_select path' do
        post :upload, params: { file: invalid_file }
        expect(response).to redirect_to(dashboard_file_select_path)
      end

      it 'sets the wrong file type alert' do
        post :upload, params: { file: invalid_file }
        expect(flash[:alert]).to eq('Please upload a .txt file.')
      end

      it 'does not call IncomeReportService' do
        expect(IncomeReportService).not_to receive(:new)
        post :upload, params: { file: invalid_file }
      end
    end

    context 'when a valid text file is uploaded' do
      let(:valid_file) do
        fixture_file_upload(
          Rails.root.join('spec', 'fixtures', 'files', 'test.txt'),
          'text/plain'
        )
      end

      # context 'when IncomeReportService returns false (invalid records found)' do
      #   before do
      #     mock_service = instance_double(IncomeReportService, process_input_file: false)
      #     allow(IncomeReportService).to receive(:new).with(valid_file).and_return(mock_service)
      #   end

      #   it 'redirects to root path' do
      #     post :upload, params: { file: valid_file }
      #     expect(response).to redirect_to(root_path)
      #   end

      #   it 'sets the invalid input notice' do
      #     post :upload, params: { file: valid_file }
      #     expect(flash[:notice]).to eq('File processed, but some input was invalid.')
      #   end
      # end

      # context 'when IncomeReportService returns true (all records valid)' do
      #   before do
      #     mock_service = instance_double(IncomeReportService, process_input_file: true)
      #     allow(IncomeReportService).to receive(:new).with(valid_file).and_return(mock_service)
      #   end

      #   it 'redirects to root path' do
      #     post :upload, params: { file: valid_file }
      #     expect(response).to redirect_to(root_path)
      #   end

      #   it 'sets the success notice' do
      #     post :upload, params: { file: valid_file }
      #     expect(flash[:notice]).to eq('File processed successfully.')
      #   end
      # end

      context 'IncomeReportService interactions' do
        # it 'initializes IncomeReportService with the uploaded file' do
        #   mock_service = instance_double(IncomeReportService, process_input_file: true)
        #   expect(IncomeReportService).to receive(:new).with(valid_file).and_return(mock_service)
        #   post :upload, params: { file: valid_file }
        # end

        it 'calls process_input_file on the service instance' do
          mock_service = instance_double(IncomeReportService)
          allow(IncomeReportService).to receive(:new).and_return(mock_service)
          expect(mock_service).to receive(:process_input_file)
          post :upload, params: { file: valid_file }
        end
      end
    end
  end

  # =====================
  # GET #report
  # =====================
  describe 'GET #report' do
    it 'returns a successful response' do
      get :report
      expect(response).to be_successful
    end

    it 'renders the report template' do
      get :report
      expect(response).to render_template(:report)
    end

    it 'assigns all patients to @patients' do
      patient1 = Patient.create!(name: 'Alice', fills: 1, value: 5)
      patient2 = Patient.create!(name: 'Bob', fills: 2, value: 10)
      get :report
      expect(assigns(:patients)).to match_array([patient1, patient2])
    end

    it 'assigns an empty collection when no patients exist' do
      Patient.delete_all
      get :report
      expect(assigns(:patients)).to be_empty
    end
  end

  # =====================
  # DELETE #delete
  # =====================
  describe 'DELETE #delete' do
    before do
      Patient.create!(name: 'Alice', fills: 1, value: 5)
      Patient.create!(name: 'Bob', fills: 2, value: 10)
    end

    it 'deletes all patient records' do
      expect {
        delete :delete
      }.to change(Patient, :count).to(0)
    end

    it 'redirects to root path' do
      delete :delete
      expect(response).to redirect_to(root_path)
    end

    it 'sets the success notice' do
      delete :delete
      expect(flash[:notice]).to eq('All Patient data deleted.')
    end

    it 'works when the patients table is already empty' do
      Patient.delete_all
      expect {
        delete :delete
      }.not_to raise_error
    end

    it 'does not leave any patients in the database' do
      delete :delete
      expect(Patient.count).to eq(0)
    end
  end

end