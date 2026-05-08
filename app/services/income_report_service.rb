# frozen_string_literal: true

# This class contains income report logic
class IncomeReportService
  def initialize(file)
    @file = file
  end

  def process_input_file
    # store invalid input records
    @invalid_input = []
    @patient_data = {}
    # Open and read each line sequentially
    File.foreach(@file.tempfile) do |line|
      process_input_record(line)
    end
    db_data = process_patient_data
    create_or_update_patients(db_data)
    save_error_data
  end

  private

    def process_input_record(line)
    record_data = line.split
    key = "#{record_data[0]} #{record_data[1]}"
    record_type = record_data[2]

    case record_type
    when "created"
      handle_created(key)
    when "filled"
      handle_filled(key)
    when "returned"
      handle_returned(key)
    else
      # dump to a text output file
      @invalid_input << "Invalid record type #{record_type}.\n"
    end
  end

  def handle_created(key)
    if @patient_data.key?(key)
      split_key = key.split(" ")
      @invalid_input << "Invalid 'created' record. A patient #{split_key[0]} and medication #{split_key[1]} record already exists.\n"
    else
      @patient_data[key] = [ 0, 0 ]
    end
  end

  def handle_filled(key)
    split_key = key.split(" ")
    unless @patient_data.key?(key)
      @invalid_input << "Invalid 'filled' record. No 'created' record for patient #{split_key[0]} and medication #{split_key[1]}.\n"
      return
    end

    @patient_data[key][0] += 1
    @patient_data[key][1] += 5
  end

  def handle_returned(key)
    split_key = key.split(" ")
    unless @patient_data.key?(key)
      @invalid_input << "Invalid 'returned' record. No 'created' record for patient #{split_key[0]} and medication #{split_key[1]}.\n"
      return
    end

    if @patient_data[key][0] < 1
      @invalid_input << "Invalid 'returned' record. " \
      "No matching 'filled' record for patient #{split_key[0]} and medication #{split_key[1]}.\n"
    else
      @patient_data[key][0] -= 1
      @patient_data[key][1] -= 6
    end
  end

  def process_patient_data
    db_data = {}
    @patient_data.each do |key, value|
      split_key = key.split(" ")
      name = split_key[0]
      if db_data.key?(name)
        # a hash entry already exists so add the data for this drug to
        # the value
        db_data[name][0] += value[0]
        db_data[name][1] += value[1]
      else
        # need to create a hash entry for this patient
        db_data[name] = [ value[0], value[1] ]
      end
    end
    db_data
  end

  def create_or_update_patients(db_data)
    db_data.each do |key, value|
      # create or update the patient records
      patient = Patient.find_or_create_by(name: key)
      patient.fills += value[0]
      patient.value += value[1]
      patient.save
    end
  end

  def save_error_data
    if @invalid_input.length > 0
      file_path = Rails.root.join("storage", "output.txt")

      File.open(file_path, "w") do |f|
        @invalid_input.each { |line| f.write(line) }
      end
      return false
    end
    true
  end
end
