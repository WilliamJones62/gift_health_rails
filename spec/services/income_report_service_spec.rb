# spec/services/income_report_service_spec.rb
require 'rails_helper'

RSpec.describe IncomeReportService, type: :service do

  # Helper to create a mock uploaded file from a string of content
  def mock_file(content)
    tempfile = Tempfile.new(['test', '.txt'])
    tempfile.write(content)
    tempfile.rewind
    file = instance_double(ActionDispatch::Http::UploadedFile)
    allow(file).to receive(:tempfile).and_return(tempfile)
    file
  end

  after(:each) do
    # Clean up any error output files created during tests
    output_path = Rails.root.join('storage', 'output.txt')
    File.delete(output_path) if File.exist?(output_path)
  end

  # =====================
  # #process_input_file
  # =====================
  describe '#process_input_file' do

    context 'with a fully valid file' do
      let(:file) do
        mock_file(
          "Alice Aspirin created\n" \
          "Alice Aspirin filled\n"
        )
      end

      it 'returns true when all records are valid' do
        result = IncomeReportService.new(file).process_input_file
        expect(result).to be true
      end

      it 'creates a patient record in the database' do
        expect {
          IncomeReportService.new(file).process_input_file
        }.to change(Patient, :count).by(1)
      end

      it 'saves the correct fills count on the patient' do
        IncomeReportService.new(file).process_input_file
        patient = Patient.find_by(name: 'Alice')
        expect(patient.fills).to eq(1)
      end

      it 'saves the correct value on the patient' do
        IncomeReportService.new(file).process_input_file
        patient = Patient.find_by(name: 'Alice')
        expect(patient.value).to eq(5)
      end

      it 'does not create an error output file' do
        IncomeReportService.new(file).process_input_file
        output_path = Rails.root.join('storage', 'output.txt')
        expect(File.exist?(output_path)).to be false
      end
    end

    context 'with a file containing invalid records' do
      let(:file) do
        mock_file("Alice Aspirin filled\n")  # filled with no created
      end

      it 'returns false when invalid records are found' do
        result = IncomeReportService.new(file).process_input_file
        expect(result).to be false
      end

      it 'creates an error output file' do
        IncomeReportService.new(file).process_input_file
        output_path = Rails.root.join('storage', 'output.txt')
        expect(File.exist?(output_path)).to be true
      end

      it 'writes the error message to the output file' do
        IncomeReportService.new(file).process_input_file
        output_path = Rails.root.join('storage', 'output.txt')
        content = File.read(output_path)
        expect(content).to include("No 'created' record")
      end
    end

    context 'with an empty file' do
      let(:file) { mock_file('') }

      it 'returns true for an empty file' do
        result = IncomeReportService.new(file).process_input_file
        expect(result).to be true
      end

      it 'does not create any patient records' do
        expect {
          IncomeReportService.new(file).process_input_file
        }.not_to change(Patient, :count)
      end
    end

    context 'with multiple patients and medications' do
      let(:file) do
        mock_file(
          "Alice Aspirin created\n" \
          "Alice Aspirin filled\n" \
          "Alice Ibuprofen created\n" \
          "Alice Ibuprofen filled\n" \
          "Bob Aspirin created\n" \
          "Bob Aspirin filled\n"
        )
      end

      it 'creates one patient record per unique patient name' do
        expect {
          IncomeReportService.new(file).process_input_file
        }.to change(Patient, :count).by(2)
      end

      it 'aggregates fills across multiple medications for the same patient' do
        IncomeReportService.new(file).process_input_file
        alice = Patient.find_by(name: 'Alice')
        expect(alice.fills).to eq(2)
      end

      it 'aggregates value across multiple medications for the same patient' do
        IncomeReportService.new(file).process_input_file
        alice = Patient.find_by(name: 'Alice')
        expect(alice.value).to eq(10)
      end
    end

    context 'with a mix of valid and invalid records' do
      let(:file) do
        mock_file(
          "Alice Aspirin created\n" \
          "Alice Aspirin filled\n" \
          "Bob Aspirin filled\n"   # invalid - no created
        )
      end

      it 'returns false' do
        result = IncomeReportService.new(file).process_input_file
        expect(result).to be false
      end

      it 'still processes and saves valid patient records' do
        IncomeReportService.new(file).process_input_file
        expect(Patient.find_by(name: 'Alice')).not_to be_nil
      end

      it 'writes errors to the output file' do
        IncomeReportService.new(file).process_input_file
        output_path = Rails.root.join('storage', 'output.txt')
        expect(File.read(output_path)).to include("No 'created' record")
      end
    end
  end

  # =====================
  # #handle_created
  # =====================
  describe '#handle_created' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    before do
      service.instance_variable_set(:@patient_data, {})
      service.instance_variable_set(:@invalid_input, [])
    end

    context 'when key does not exist' do
      it 'adds the key to patient_data with default values [0, 0]' do
        service.send(:handle_created, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data))
          .to eq({ 'Alice Aspirin' => [0, 0] })
      end

      it 'does not add an error to invalid_input' do
        service.send(:handle_created, 'Alice Aspirin')
        expect(service.instance_variable_get(:@invalid_input)).to be_empty
      end
    end

    context 'when key already exists' do
      before do
        service.instance_variable_set(
          :@patient_data, { 'Alice Aspirin' => [1, 5] }
        )
      end

      it 'does not overwrite the existing patient_data entry' do
        service.send(:handle_created, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)['Alice Aspirin'])
          .to eq([1, 5])
      end

      it 'adds an already exists error to invalid_input' do
        service.send(:handle_created, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include('already exists')
      end

      it 'includes the patient name in the error message' do
        service.send(:handle_created, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include('Alice')
      end

      it 'includes the medication name in the error message' do
        service.send(:handle_created, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include('Aspirin')
      end
    end
  end

  # =====================
  # #handle_filled
  # =====================
  describe '#handle_filled' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    before do
      service.instance_variable_set(:@invalid_input, [])
    end

    context 'when key exists in patient_data' do
      before do
        service.instance_variable_set(
          :@patient_data, { 'Alice Aspirin' => [0, 0] }
        )
      end

      it 'increments fills by 1' do
        service.send(:handle_filled, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)['Alice Aspirin'][0])
          .to eq(1)
      end

      it 'increments value by 5' do
        service.send(:handle_filled, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)['Alice Aspirin'][1])
          .to eq(5)
      end

      it 'does not add an error to invalid_input' do
        service.send(:handle_filled, 'Alice Aspirin')
        expect(service.instance_variable_get(:@invalid_input)).to be_empty
      end

      it 'accumulates correctly across multiple fills' do
        service.send(:handle_filled, 'Alice Aspirin')
        service.send(:handle_filled, 'Alice Aspirin')
        data = service.instance_variable_get(:@patient_data)['Alice Aspirin']
        expect(data).to eq([2, 10])
      end
    end

    context 'when key does not exist in patient_data' do
      before do
        service.instance_variable_set(:@patient_data, {})
      end

      it 'adds a no created record error to invalid_input' do
        service.send(:handle_filled, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include("No 'created' record")
      end

      it 'includes the patient name in the error message' do
        service.send(:handle_filled, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include('Alice')
      end

      it 'includes the medication name in the error message' do
        service.send(:handle_filled, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include('Aspirin')
      end

      it 'does not modify patient_data' do
        service.send(:handle_filled, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)).to be_empty
      end
    end
  end

  # =====================
  # #handle_returned
  # =====================
  describe '#handle_returned' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    before do
      service.instance_variable_set(:@invalid_input, [])
    end

    context 'when key exists and fills > 0' do
      before do
        service.instance_variable_set(
          :@patient_data, { 'Alice Aspirin' => [1, 5] }
        )
      end

      it 'decrements fills by 1' do
        service.send(:handle_returned, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)['Alice Aspirin'][0])
          .to eq(0)
      end

      it 'decrements value by 6' do
        service.send(:handle_returned, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)['Alice Aspirin'][1])
          .to eq(-1)
      end

      it 'does not add an error to invalid_input' do
        service.send(:handle_returned, 'Alice Aspirin')
        expect(service.instance_variable_get(:@invalid_input)).to be_empty
      end
    end

    context 'when key exists but fills is 0' do
      before do
        service.instance_variable_set(
          :@patient_data, { 'Alice Aspirin' => [0, 0] }
        )
      end

      it 'adds a no matching filled record error to invalid_input' do
        service.send(:handle_returned, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include("No matching 'filled' record")
      end

      it 'includes the patient name in the error message' do
        service.send(:handle_returned, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include('Alice')
      end

      it 'does not modify fills or value' do
        service.send(:handle_returned, 'Alice Aspirin')
        data = service.instance_variable_get(:@patient_data)['Alice Aspirin']
        expect(data).to eq([0, 0])
      end
    end

    context 'when key does not exist in patient_data' do
      before do
        service.instance_variable_set(:@patient_data, {})
      end

      it 'adds a no created record error to invalid_input' do
        service.send(:handle_returned, 'Alice Aspirin')
        invalid = service.instance_variable_get(:@invalid_input)
        expect(invalid.first).to include("No 'created' record")
      end

      it 'does not modify patient_data' do
        service.send(:handle_returned, 'Alice Aspirin')
        expect(service.instance_variable_get(:@patient_data)).to be_empty
      end
    end
  end

  # =====================
  # #process_input_record
  # =====================
  describe '#process_input_record' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    before do
      service.instance_variable_set(:@patient_data, {})
      service.instance_variable_set(:@invalid_input, [])
    end

    it 'calls handle_created for a created record' do
      expect(service).to receive(:handle_created).with('Alice Aspirin')
      service.send(:process_input_record, 'Alice Aspirin created')
    end

    it 'calls handle_filled for a filled record' do
      expect(service).to receive(:handle_filled).with('Alice Aspirin')
      service.send(:process_input_record, 'Alice Aspirin filled')
    end

    it 'calls handle_returned for a returned record' do
      expect(service).to receive(:handle_returned).with('Alice Aspirin')
      service.send(:process_input_record, 'Alice Aspirin returned')
    end

    it 'adds an error for an unknown record type' do
      service.send(:process_input_record, 'Alice Aspirin unknown')
      invalid = service.instance_variable_get(:@invalid_input)
      expect(invalid.first).to include('Invalid record type unknown')
    end

    it 'does not call any handler for an unknown record type' do
      expect(service).not_to receive(:handle_created)
      expect(service).not_to receive(:handle_filled)
      expect(service).not_to receive(:handle_returned)
      service.send(:process_input_record, 'Alice Aspirin unknown')
    end
  end

  # =====================
  # #process_patient_data
  # =====================
  describe '#process_patient_data' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    it 'aggregates fills and value for multiple medications per patient' do
      service.instance_variable_set(:@patient_data, {
        'Alice Aspirin'   => [1, 5],
        'Alice Ibuprofen' => [2, 10]
      })
      db_data = service.send(:process_patient_data)
      expect(db_data['Alice']).to eq([3, 15])
    end

    it 'keeps separate entries for different patients' do
      service.instance_variable_set(:@patient_data, {
        'Alice Aspirin' => [1, 5],
        'Bob Aspirin'   => [2, 10]
      })
      db_data = service.send(:process_patient_data)
      expect(db_data['Alice']).to eq([1, 5])
      expect(db_data['Bob']).to eq([2, 10])
    end

    it 'returns an empty hash for empty patient_data' do
      service.instance_variable_set(:@patient_data, {})
      expect(service.send(:process_patient_data)).to eq({})
    end

    it 'returns a single entry for one patient with one medication' do
      service.instance_variable_set(:@patient_data, {
        'Alice Aspirin' => [1, 5]
      })
      db_data = service.send(:process_patient_data)
      expect(db_data).to eq({ 'Alice' => [1, 5] })
    end
  end

  # =====================
  # #create_or_update_patients
  # =====================
  describe '#create_or_update_patients' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    it 'creates a new patient when one does not exist' do
      expect {
        service.send(:create_or_update_patients, { 'Alice' => [1, 5] })
      }.to change(Patient, :count).by(1)
    end

    it 'sets the correct fills on the new patient' do
      service.send(:create_or_update_patients, { 'Alice' => [1, 5] })
      expect(Patient.find_by(name: 'Alice').fills).to eq(1)
    end

    it 'sets the correct value on the new patient' do
      service.send(:create_or_update_patients, { 'Alice' => [1, 5] })
      expect(Patient.find_by(name: 'Alice').value).to eq(5)
    end

    it 'updates an existing patient record' do
      Patient.create!(name: 'Alice', fills: 1, value: 5)
      service.send(:create_or_update_patients, { 'Alice' => [2, 10] })
      patient = Patient.find_by(name: 'Alice')
      expect(patient.fills).to eq(3)
      expect(patient.value).to eq(15)
    end

    it 'creates multiple patients from multiple entries' do
      expect {
        service.send(:create_or_update_patients, {
          'Alice' => [1, 5],
          'Bob'   => [2, 10]
        })
      }.to change(Patient, :count).by(2)
    end

    it 'does nothing when db_data is empty' do
      expect {
        service.send(:create_or_update_patients, {})
      }.not_to change(Patient, :count)
    end
  end

  # =====================
  # #save_error_data
  # =====================
  describe '#save_error_data' do
    let(:service) { IncomeReportService.new(mock_file('')) }

    context 'when there are no invalid records' do
      before do
        service.instance_variable_set(:@invalid_input, [])
      end

      it 'returns true' do
        expect(service.send(:save_error_data)).to be true
      end

      it 'does not create an output file' do
        service.send(:save_error_data)
        output_path = Rails.root.join('storage', 'output.txt')
        expect(File.exist?(output_path)).to be false
      end
    end

    context 'when there are invalid records' do
      before do
        service.instance_variable_set(
          :@invalid_input,
          ["Invalid record type unknown.\n", "Another error.\n"]
        )
      end

      it 'returns false' do
        expect(service.send(:save_error_data)).to be false
      end

      it 'creates the output file' do
        service.send(:save_error_data)
        output_path = Rails.root.join('storage', 'output.txt')
        expect(File.exist?(output_path)).to be true
      end

      it 'writes all error lines to the output file' do
        service.send(:save_error_data)
        content = File.read(Rails.root.join('storage', 'output.txt'))
        expect(content).to include('Invalid record type unknown.')
        expect(content).to include('Another error.')
      end
    end
  end

end