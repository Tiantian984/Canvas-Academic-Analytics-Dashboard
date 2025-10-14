# Project 3
### Group2
- A Ruby + JavaScript web app for Project 3 that turns CarmenCanvas course data into something actually easy and clear to look at. Here, you can easily keep track of your assignment performance. Warm color tones were chosen to create a fresh and charming aesthetic.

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
gem install httparty dotenv
```

### 3. Setup
1. Get Token:

2. Login to Canvas: https://osu.instructure.com

3. Click Account → Settings on the left
4. Scroll to Approved Integrations
5. Click + New Access Token
6. Fill in:

    Purpose: CSE 3901 Project
    
    Expires: Choose a date after the course ends 
7. Click Generate Token
8. Copy the token immediately (only shown once! Save it!)

9. Configure Token:
10. Create a .env file in the root directory and include Canvas API token:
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
│   ├── styles.css             # UI styling
│   ├── index.html             # home page
│   └── pic/pic2/pic3.jpg      # pictures
│
├── app.js                    # Defines backend API endpoints
├── main.rb                   # Sinatra-style app entry point
├── .env                      # Stores Canvas API token (not committed)
├── .gitignore                # Excludes .env from version control
├── Gemfile                   # Ruby gem dependencies
├── Gemfile.lock              # # Dependency lock file 
├── README.md                 # Project documentation
├── server.rb                 # Sinatra API server providing Canvas data endpoints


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



