require 'dotenv/load'
require_relative 'lib/carmen_client'
require 'json'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "=" * 70
puts "Debug: Raw Grade Data"
puts "=" * 70

# 获取所有课程
all_courses = client.get_all_semesters_courses
puts "\n[Step 1] All Courses:"
puts "Found #{all_courses.length} courses"

all_courses.first(3).each do |course|
  puts "\nCourse: #{course['name']}"
  puts "  ID: #{course['id']}"
  puts "  Status: #{course['workflow_state']}"
end

# 选择一门 AU24 课程来详细检查
au24_courses = client.get_current_courses("AU24")
if au24_courses.empty?
  puts "\n❌ No AU24 courses found"
  exit
end

test_course = au24_courses.first
course_id = test_course['id']
course_name = test_course['name']

puts "\n" + "=" * 70
puts "[Step 2] Testing Course: #{course_name}"
puts "Course ID: #{course_id}"
puts "=" * 70

# 获取原始成绩数据
raw_grades = client.get_grades(course_id)

puts "\nRaw grade data (first 3 assignments):"
raw_grades.first(3).each do |assignment|
  puts "\nAssignment: #{assignment['name']}"
  puts "  Points Possible: #{assignment['points_possible']}"
  
  submission = assignment['submission']
  if submission
    puts "  Submission:"
    puts "    Score: #{submission['score']}"
    puts "    Grade: #{submission['grade']}"
    puts "    Workflow State: #{submission['workflow_state']}"
    puts "    Submitted At: #{submission['submitted_at']}"
  else
    puts "  No submission data"
  end
end

puts "\n" + "=" * 70
puts "[Step 3] Calculate Grade Summary"
puts "=" * 70

# 手动计算
total_score = 0
total_possible = 0
graded_count = 0

puts "\nCalculation details:"
raw_grades.each do |assignment|
  submission = assignment['submission']
  if submission && submission['score'] && assignment['points_possible']
    score = submission['score']
    possible = assignment['points_possible']
    
    puts "#{assignment['name']}: #{score}/#{possible}"
    
    total_score += score
    total_possible += possible
    graded_count += 1
  end
end

puts "\nTotal Score: #{total_score}"
puts "Total Possible: #{total_possible}"
puts "Graded Count: #{graded_count}"

if total_possible > 0
  percentage = (total_score / total_possible * 100).round(2)
  puts "Percentage: #{percentage}%"
else
  puts "No graded assignments"
end

puts "\n" + "=" * 70
puts "[Step 4] Test get_course_grade_summary"
puts "=" * 70

grade_summary = client.get_course_grade_summary(course_id)

if grade_summary
  puts "\nGrade Summary Result:"
  puts JSON.pretty_generate(grade_summary)
else
  puts "❌ grade_summary returned nil"
end

puts "\n" + "=" * 70
puts "Debug completed"
puts "=" * 70