require 'dotenv/load'
require_relative 'lib/carmen_client'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "=" * 60
puts "Test get_assignments(course_id)"
puts "=" * 60

# 先获取当前课程列表
puts "\nStep 1: Get your courses"
courses = client.get_current_courses("AU24")

if courses.empty?
  puts " No courses found"
  exit
end

puts " Found #{courses.length} courses:\n"
courses.each_with_index do |course, index|
  puts "#{index + 1}. #{course['name']}"
  puts "   ID: #{course['id']}"
end

# 选择第一门课程测试
test_course = courses.first
course_id = test_course['id']
course_name = test_course['name']

puts "\n" + "=" * 60
puts "Step 2: Get assignments for: #{course_name}"
puts "Course ID: #{course_id}"
puts "=" * 60

# 获取作业
assignments = client.get_assignments(course_id)

if assignments.is_a?(Hash) && assignments['error']
  puts " Error: #{assignments['message']}"
  exit
end

if assignments.is_a?(Array)
  puts "\n Found #{assignments.length} assignments:\n"
  
  assignments.first(10).each_with_index do |assignment, index|
    puts "\n#{index + 1}. #{assignment['name']}"
    puts "   ID: #{assignment['id']}"
    puts "   Due: #{assignment['due_at'] || 'No due date'}"
    puts "   Points: #{assignment['points_possible'] || 'N/A'}"
    puts "   Status: #{assignment['workflow_state']}"
  end
  
  if assignments.length > 10
    puts "\n... and #{assignments.length - 10} more assignments"
  end
else
  puts " Unexpected response type"
end

puts "\n" + "=" * 60
puts "Test completed!"
puts "=" * 60