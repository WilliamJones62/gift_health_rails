# Income Report Rails README
This application takes a text input file containing patient prescription history data and outputs a report of the number of 'filled' prescriptions and the dollar value generated for each patient.

## Environment

The application uses 
* Ruby version 3.4.4
* Rails version 8.1.3

## Running the code

Run 'bundle install' to install the gems

Run 'rails db:migrate'. This application uses sqlite3.

To run the tests navigate to the main directory of the repo and run 
'bundle exec rspec'

To run the application navigate to the main directory of the repo and run 
'rails s'. The application is running on localhost:3000.

## Code design

There are 2 pages in the app, the file select, and the patient report pages. The file select page only allows text files to be selected for processing. No other validation is performed. A service (IncomeReportService) reads through the text file sequentially and accumulates the count of all current filled prescriptions and dollar values for each patient. It also writes out a text file containing all errors encountered while processing the input data

## License

The application is available as open source under the terms of the [MIT License](https://opensource.org).
