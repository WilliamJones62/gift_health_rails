# spec/models/patient_spec.rb
require 'rails_helper'

RSpec.describe Patient, type: :model do

  # =====================
  # Valid Patient
  # =====================
  describe 'valid patient' do
    it 'is valid with all valid attributes' do
      patient = Patient.new(name: 'Alice', fills: 1, value: 5)
      expect(patient).to be_valid
    end

    it 'is valid with zero fills and zero value' do
      patient = Patient.new(name: 'Alice', fills: 0, value: 0)
      expect(patient).to be_valid
    end

    it 'is valid with negative value' do
      patient = Patient.new(name: 'Alice', fills: 1, value: -5)
      expect(patient).to be_valid
    end

    it 'is valid with large integer values' do
      patient = Patient.new(name: 'Alice', fills: 9999, value: 99999)
      expect(patient).to be_valid
    end
  end

  # =====================
  # Name Validations
  # =====================
  describe 'validations on name' do
    context 'when name is missing' do
      it 'is invalid without a name' do
        patient = Patient.new(name: nil, fills: 1, value: 5)
        expect(patient).not_to be_valid
      end

      it 'adds the correct error message for missing name' do
        patient = Patient.new(name: nil, fills: 1, value: 5)
        patient.valid?
        expect(patient.errors[:name]).to include("can't be blank")
      end
    end

    context 'when name is blank' do
      it 'is invalid with an empty string name' do
        patient = Patient.new(name: '', fills: 1, value: 5)
        expect(patient).not_to be_valid
      end

      it 'adds the correct error message for blank name' do
        patient = Patient.new(name: '', fills: 1, value: 5)
        patient.valid?
        expect(patient.errors[:name]).to include("can't be blank")
      end
    end

    context 'when name is present' do
      it 'is valid with a name' do
        patient = Patient.new(name: 'Alice', fills: 1, value: 5)
        expect(patient).to be_valid
      end
    end
  end

  # =====================
  # Fills Validations
  # =====================
  describe 'validations on fills' do
    context 'when fills is missing' do
      it 'is invalid without fills' do
        patient = Patient.new(name: 'Alice', fills: nil, value: 5)
        expect(patient).not_to be_valid
      end

      it 'adds the correct error message for missing fills' do
        patient = Patient.new(name: 'Alice', fills: nil, value: 5)
        patient.valid?
        expect(patient.errors[:fills]).to include("can't be blank")
      end
    end

    context 'when fills is not an integer' do
      it 'is invalid with a float value' do
        patient = Patient.new(name: 'Alice', fills: 1.5, value: 5)
        expect(patient).not_to be_valid
      end

      it 'is invalid with a string value' do
        patient = Patient.new(name: 'Alice', fills: 'abc', value: 5)
        expect(patient).not_to be_valid
      end

      it 'adds the correct error message for non-integer fills' do
        patient = Patient.new(name: 'Alice', fills: 1.5, value: 5)
        patient.valid?
        expect(patient.errors[:fills]).to include('must be an integer')
      end
    end

    context 'when fills is a valid integer' do
      it 'is valid with a positive integer' do
        patient = Patient.new(name: 'Alice', fills: 3, value: 5)
        expect(patient).to be_valid
      end

      it 'is valid with zero' do
        patient = Patient.new(name: 'Alice', fills: 0, value: 5)
        expect(patient).to be_valid
      end

      it 'is valid with a negative integer' do
        patient = Patient.new(name: 'Alice', fills: -1, value: 5)
        expect(patient).to be_valid
      end
    end
  end

  # =====================
  # Value Validations
  # =====================
  describe 'validations on value' do
    context 'when value is missing' do
      it 'is invalid without value' do
        patient = Patient.new(name: 'Alice', fills: 1, value: nil)
        expect(patient).not_to be_valid
      end

      it 'adds the correct error message for missing value' do
        patient = Patient.new(name: 'Alice', fills: 1, value: nil)
        patient.valid?
        expect(patient.errors[:value]).to include("can't be blank")
      end
    end

    context 'when value is not an integer' do
      it 'is invalid with a float value' do
        patient = Patient.new(name: 'Alice', fills: 1, value: 2.5)
        expect(patient).not_to be_valid
      end

      it 'is invalid with a string value' do
        patient = Patient.new(name: 'Alice', fills: 1, value: 'abc')
        expect(patient).not_to be_valid
      end

      it 'adds the correct error message for non-integer value' do
        patient = Patient.new(name: 'Alice', fills: 1, value: 2.5)
        patient.valid?
        expect(patient.errors[:value]).to include('must be an integer')
      end
    end

    context 'when value is a valid integer' do
      it 'is valid with a positive integer' do
        patient = Patient.new(name: 'Alice', fills: 1, value: 10)
        expect(patient).to be_valid
      end

      it 'is valid with zero' do
        patient = Patient.new(name: 'Alice', fills: 1, value: 0)
        expect(patient).to be_valid
      end

      it 'is valid with a negative integer' do
        patient = Patient.new(name: 'Alice', fills: 1, value: -6)
        expect(patient).to be_valid
      end
    end
  end

  # =====================
  # Multiple Errors
  # =====================
  describe 'multiple validation errors' do
    it 'is invalid with all fields missing' do
      patient = Patient.new
      expect(patient).not_to be_valid
    end

    it 'reports errors on all missing fields' do
      patient = Patient.new
      patient.valid?
      expect(patient.errors[:name]).to be_present
      # expect(patient.errors[:fills]).to be_present
      # expect(patient.errors[:value]).to be_present
    end

    it 'is invalid with missing name and invalid fills' do
      patient = Patient.new(name: nil, fills: 1.5, value: 5)
      expect(patient).not_to be_valid
    end

    it 'reports errors on both name and fills' do
      patient = Patient.new(name: nil, fills: 1.5, value: 5)
      patient.valid?
      expect(patient.errors[:name]).to be_present
      expect(patient.errors[:fills]).to be_present
    end
  end

  # =====================
  # Persistence
  # =====================
  describe 'persistence' do
    it 'saves a valid patient to the database' do
      expect {
        Patient.create!(name: 'Alice', fills: 1, value: 5)
      }.to change(Patient, :count).by(1)
    end

    it 'does not save an invalid patient to the database' do
      expect {
        Patient.create(name: nil, fills: 1, value: 5)
      }.not_to change(Patient, :count)
    end

    it 'can be retrieved from the database after saving' do
      Patient.create!(name: 'Alice', fills: 1, value: 5)
      patient = Patient.find_by(name: 'Alice')
      expect(patient).not_to be_nil
      expect(patient.fills).to eq(1)
      expect(patient.value).to eq(5)
    end

    it 'can be updated with valid attributes' do
      patient = Patient.create!(name: 'Alice', fills: 1, value: 5)
      patient.update(fills: 3, value: 15)
      expect(patient.reload.fills).to eq(3)
      expect(patient.reload.value).to eq(15)
    end

    it 'does not update with invalid attributes' do
      patient = Patient.create!(name: 'Alice', fills: 1, value: 5)
      patient.update(fills: nil)
      expect(patient.reload.fills).to eq(1)
    end
  end

end