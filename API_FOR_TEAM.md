# Canvas API- Project3，Group2 
Canvas API wrapper for quick start

Author: Yuhan Zhou

## Quick Start

### 1. Install Dependencies
```bash 
bundle install
```
If you don't have a Gemfile, install these gems:

```bash
gem install httparty dotenv
```
### 2.Configure Canvas Token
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
10. Create a .env file in the project root directory:
```bash
CANVAS_TOKEN=paste_your_token_here
```
Important:

- No spaces
- No quotes
- No blank lines before or after token
- Ensure file encoding is UTF-8

### 3.Test API
#### Verify Token is loaded correctly:
```bash
ruby check_token.rb

#Should display:
Token loaded
Token prefix: 4557~K7uwXH...
```
#### Run complete test:
```bash
ruby test_api.rb
#Should see all tests pass
```
#### Run quick test:
```bash
ruby quick_test.rb
```

### 4. Start Using
```bash
rubyrequire 'dotenv/load'
require_relative 'lib/carmen_client'

# Initialize client
client = CarmenClient.new(ENV['CANVAS_TOKEN'])

# Get courses
courses = client.get_current_courses("AU24")
puts "Found #{courses.length} courses"

# Get assignments
assignments = client.get_all_upcoming_assignments(7)
puts "#{assignments.length} assignments due in next 7 days"
```

## Project Structure
```bash
project/
├── .env                      # Token config (DON'T push to Github! Security risk)
├── Gemfile                   # Dependency management
├── lib/
│   └── carmen_client.rb      # Core API wrapper (use this)
├── test_api.rb               # Complete function test
├── quick_test.rb             # Quick test
├── check_token.rb            # Token verification tool
└── API_USAGE.md              # Detailed API documentation ← See all methods here
```
### Common Functions
#### Get Course List
```bash
courses = client.get_current_courses("AU24")
```
#### Get Upcoming Assignments
```bash
# All courses' assignments due in next 7 days
assignments = client.get_all_upcoming_assignments(7)
```
#### Get Grades
```bash
grades = client.get_all_grades
```
#### Get Announcements
```bash
announcements = client.get_all_announcements(5)
```

###  Common Issues

#### Q: Token loading failed?
#### Check steps:

- Run ruby check_token.rb
- Confirm .env file exists
- Confirm file content format is correct:
```bash
CANVAS_TOKEN=4567~your_complete_token
```
- Confirm file encoding is UTF-8 (not UTF-16)

### Solution:
```bash
# Recreate .env file
Remove-Item .env -Force
$content = 'CANVAS_TOKEN=your_token'
[System.IO.File]::WriteAllText("$PWD\.env", $content, [System.Text.UTF8Encoding]::new($false))
```

#### Q:  API returns "Unauthorized" error?
#### Possible causes:
- Token expired → Regenerate token
- Token was revoked → Check Canvas
- Token not loaded correctly → Run ruby check_token.rb

Solution:
Regenerate token and update .env file

#### Q: Why is some data empty?
#### Possible causes:
- Course doesn't have that type of data (e.g., no announcements, no assignments)
- Course status is not available
- You don't have permission to access that data
Check method:
```bash
result = client.get_announcements(course_id)
if result.is_a?(Array) && result.empty?
  puts "This course indeed has no announcements"
elsif result['error']
  puts "Error occurred: #{result['message']}"
end
```

#### Q: How to handle time zones?
Canvas API returns UTC time, needs conversion:
rubyrequire 'time'
```bash
require 'time'

due_at = assignment['due_at']  # "2024-10-20T23:59:00Z"
utc_time = Time.parse(due_at)
local_time = utc_time.localtime

puts local_time.strftime('%Y-%m-%d %H:%M')  # "2024-10-20 19:59"
```

#### Q: How to group assignments by date?
```bash
require 'date'

assignments = client.get_all_upcoming_assignments(7)

grouped = assignments.group_by do |a|
  Date.parse(a['due_at']).strftime('%Y-%m-%d')
end

grouped.sort.each do |date, assignments|
  puts "\n#{date}:"
  assignments.each { |a| puts "  - #{a['name']}" }
end
```

##  Documentation Links
Canvas Official API: https://canvas.instructure.com/doc/api/

###  Development Recommendations
1. Editor Settings
Create .editorconfig in the project:
```bash
root = true

[*]
charset = utf-8
end_of_line = lf

[*.env]
charset = utf-8
```
2. Git Settings
Ensure .env file is not committed to Git.
Check .gitignore contains:
```bash
.env
```
3. Test-Driven Development

After modifying code, run ruby quick_test.rb for quick verification
Before committing, run ruby test_api.rb for complete testing

4. Error Handling
Always check return values:
```bash
result = client.get_courses

if result.is_a?(Hash) && result['error']
  puts "Error: #{result['message']}"
  # Handle error
else
  # Process data normally
end
```

## TIPS FOR WORK
### Responsibility Division (Reference)
API: Yuhan Zhou

- Maintain lib/carmen_client.rb
- Add new features
- Fix bugs

### Frontend Members:

- Call API to create Web interface
- Page Design and Layout 
- No need to modify carmen_client.rb

### Data Analysis Members:

- Use API to fetch data
- Perform analysis and visualization
- Develop logic to support frontend functionality


