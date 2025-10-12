require 'dotenv/load'
require_relative 'lib/carmen_client'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "=" * 70
puts "Semester Grade Analysis Test"
puts "=" * 70

# Test 1: Get all statistics
puts "\n[Test 1] Overall Statistics"
puts "-" * 70
stats = client.get_overall_statistics

puts "Total Courses: #{stats['total_courses']}"
puts "Average GPA: #{stats['avg_gpa']}"
puts "Average Score: #{stats['avg_score']}%"
puts "Semesters: #{stats['semesters'].join(', ')}"

# Test 2: Get grades by semester
puts "\n[Test 2] Grades by Semester"
puts "-" * 70

semester_grades = client.get_grades_by_semester

semester_grades.keys.sort.reverse.each do |semester|
  data = semester_grades[semester]
  
  puts "\n#{semester}"
  puts "  Term GPA: #{data['term_gpa']} · Term Avg: #{data['term_avg_score']}%"
  puts ""
  
  if data['courses'].any?
    data['courses'].each do |course|
      puts "  #{course['course_code']}"
      puts "    Grade: #{course['grade']} · Score: #{course['score']}% · GPA: #{course['gpa']}"
    end
  else
    puts "  No graded courses"
  end
end

# Test 3: Test individual functions
puts "\n[Test 3] Individual Function Tests"
puts "-" * 70

# Test get_courses_by_semester
puts "\nget_courses_by_semester:"
courses_by_sem = client.get_courses_by_semester
courses_by_sem.each do |sem, courses|
  puts "  #{sem}: #{courses.length} courses"
end

# Test get_all_semesters_courses
puts "\nget_all_semesters_courses:"
all_courses = client.get_all_semesters_courses
puts "  Total: #{all_courses.length} courses"

puts "\n" + "=" * 70
puts "Test completed!"
puts "=" * 70