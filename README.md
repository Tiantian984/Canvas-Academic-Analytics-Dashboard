# Canvas-Academic-Analytics-Dashboard

A Ruby and JavaScript web application that brings CarmenCanvas course data into a clear, organized academic dashboard. Track assignment scores, review grading status, and explore performance trends through interactive charts and a warm, cohesive interface.

## Environment and Setup

### 1. Prerequisites

- Ruby
- Bundler
- Internet access to reach CarmenCanvas API

### 2. Install Dependencies

```bash
bundle install
gem install sinatra rackup puma prawn minitest
```

### 3. Configure Canvas Access

1. Log in to [CarmenCanvas](https://osu.instructure.com).
2. Open **Account → Settings** and scroll to **Approved Integrations**.
3. Select **New Access Token**, enter a purpose and expiration date, and generate the token.
4. Copy the token and create a `.env` file in the project root:

```dotenv
CANVAS_TOKEN=your_token_here
```

Keep `.env` local; it is excluded from version control. The dashboard's course summary currently selects courses containing `AU25` in their names; adjust the term filter in `main.rb` to match your semester.

## Running the Application

1. Start the server:

```bash
ruby main.rb
```

2. Open [http://localhost:4567](http://localhost:4567) in your browser.

Course and assignment data may take a few seconds to load while the application retrieves it from Canvas.


## Project Structure

```text
Canvas-Academic-Analytics-Dashboard/
├── lib/
│   ├── carmen_client.rb       # Handles API calls to Canvas
│   ├── data_processor.rb      # Filters & formats course/assignment data
│   ├── formatter.rb           # Optional formatter module
│   └── gradesASearch.rb       # Course search and PDF export utilities
│
├── output/
│   ├── course.html            # Main page for assignment list
│   ├── course.js              # Frontend script for rendering data
│   ├── styles.css             # UI styling
│   ├── index.html             # Home page
│   └── pic*.jpg              # Interface images
│
├── app.js                    # Frontend dashboard rendering and API requests
├── main.rb                   # Main Sinatra application and dashboard API endpoints
├── .env                      # Stores Canvas API token (not committed)
├── .gitignore                # Excludes .env from version control
├── Gemfile                   # Ruby gem dependencies
├── Gemfile.lock              # Dependency lock file
├── README.md                 # Project documentation
└── server.rb                 # Alternative Sinatra server for course data endpoints
```

### Example API Call Flow

`GET /api/assignments?course_id=123456` returns the course name and a list of assignments. Each assignment includes `id`, `name`, `html_url`, `score`, `out_of`, and `status`.

## Features

- **Canvas Integration:** Retrieves course and assignment data directly from the CarmenCanvas API.
- **Assignment Dashboard:** Lists assignments with scores, grading status, and direct links to Canvas pages.
- **Performance Visualization:** Uses bar and line charts to present course scores and assignment performance.
- **Responsive Interface:** Built with HTML, CSS, JavaScript, and Chart.js.
- **Modular Backend:** Separates API access, data processing, and Sinatra request handling.

## Testing

The Minitest unit tests cover course filtering, grade merging, instructor and assignment data processing, and error handling. They use stubbed data and run without a Canvas token or network connection:

```bash
ruby test/test_carmen_client.rb
ruby test/test_processor.rb
```

An optional live check validates your `CANVAS_TOKEN` and prints current courses and assignments:

```bash
ruby test/test_carmen_live.rb
```


