class DashboardController < ApplicationController
  def file_select
  end

  def upload
    file = params[:file]
    # Validate the file entered by user
    return redirect_to dashboard_file_select_path, alert: "No file selected." if !file.present?
    # Validate the file type
    return redirect_to dashboard_file_select_path, alert: "Please upload a .txt file." if file&.content_type != "text/plain"

    ir_service = IncomeReportService.new(file).process_input_file
    if !ir_service
      redirect_to root_path, notice: "File processed, but some input was invalid."
    else
      redirect_to root_path, notice: "File processed successfully."
    end
  end

  def report
    @patients = Patient.all
  end

  def delete
    Patient.delete_all
    redirect_to root_path, notice: "All Patient data deleted."
  end
end
