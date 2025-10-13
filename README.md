# Project 3
### Group2
- This is a Ruby + JavaScript web application built for 3901 Project 3,  designed to fetch and display CarmenCanvas course and assignment data via API calls.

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



## Testing



