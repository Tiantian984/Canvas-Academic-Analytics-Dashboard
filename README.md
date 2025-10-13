# Project 3
### Group2
- A Ruby + JavaScript web app for Project 3 that turns CarmenCanvas course data into something actually easy and clear to look at. Here, you can easily keep track of your assignment performance. Everything under control!

## Contributing*
Team Members:
Yuhan Zhou,
Yuhui Tian,
kyle park,
XuLu 

#### Environment

### 1. Prerequisites

- Ruby (2.7 or later)
- Bundler
- Internet access to reach CarmenCanvas API

### 2. Install dependencies

```bash
bundle install
```

### 3. Setup
Create a .env file in the root directory and include your Canvas API token:
```bash
CANVAS_API_TOKEN=your_token_here
```

## Running the Application
1. Start the server:
```bash
ruby main.rb
```
2. Open your brower and visit:
```bash
http://localhost:4567
```

## Project Structure(MVC framework)
```text
project3/
├── lib/
│   ├── carmen_client.rb       # Handles API calls to Canvas
│   ├── data_processor.rb      # Filters & formats course/assignment data
│   └── formatter.rb           # Optional formatter module
│
├── output/
│   ├── course.html            # Main page for assignment list
│   ├── course.js              # Frontend script for rendering data
│   └── styles.css             # UI styling
│
├── app.js                    # Defines backend API endpoints
├── main.rb                   # Sinatra-style app entry point
├── .env                      # Stores Canvas API token (not committed)
├── .gitignore                # Excludes .env from version control
├── Gemfile                   # Ruby gem dependencies
├── README.md                 # Project documentation

```
### Example API Call Flow
- /api/assignments?course_id=123456
- Returns course name and list of assignments
- Each assignment includes:
- name, html_url, score, out_of, status       

## Feature

- Real-time Data Fetching. Retrieves up-to-date course and assignment data directly from CarmenCanvas API.
- Assignment Dashboard. Lists all assignments with scores, grading status, and quick links to Canvas pages.
- Performance Visualization. Renders charts (bar & line) to visualize your learning trends over time:)
- Clean, Responsive UI. Built with HTML, CSS, and Chart.js for a modern, minimal interface.
- Modular Backend Design. Implemented with Sinatra and Ruby for maintainable API logic.

## Testing
All tests are written with Minitest. The project includes two main unit test files — test/test_carmen_client.rb and test/test_processor.rb — which verify course filtering, grade merging, instructor and assignment data processing, and error handling. These tests use stubbed data, so they run offline without accessing the Canvas API. An optional live test , test/test_carmen_live.rb, connects to the real API to check your token and print current courses and assignments. To run tests, make sure your .env file includes both CANVAS_TOKEN and CANVAS_API_TOKEN, install dependencies with bundle install, and execute the test files with bundle exec ruby. This ensures the backend data processing works correctly before integrating with the frontend.


