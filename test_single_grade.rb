require 'dotenv/load'
require_relative 'lib/carmen_client'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "=" * 60
puts "Test get_grades(course_id)"
puts "=" * 60

# Step 1: 获取课程列表
puts "\nStep 1: Get your courses"
courses = client.get_current_courses("AU24")

if courses.empty?
  puts "No courses found"
  exit
end

puts "Found #{courses.length} courses:"
courses.each_with_index do |course, index|
  puts "#{index + 1}. #{course['name']} (ID: #{course['id']})"
end

# Step 2: 选择第一门课程
test_course = courses.first
course_id = test_course['id']
course_name = test_course['name']

puts "\n" + "=" * 60
puts "Step 2: Get grades for: #{course_name}"
puts "Course ID: #{course_id}"
puts "=" * 60

# Step 3: 获取成绩
grades = client.get_grades(course_id)

if grades.is_a?(Hash) && grades['error']
  puts "Error: #{grades['message']}"
  exit
end

if grades.is_a?(Array)
  puts "\nFound #{grades.length} assignments with submission info:"
  puts ""
  
  # 统计
  total_score = 0
  total_possible = 0
  graded_count = 0
  
  # 显示前 10 个
  grades.first(10).each_with_index do |assignment, index|
    name = assignment['name']
    possible = assignment['points_possible']
    submission = assignment['submission']
    
    puts "#{index + 1}. #{name}"
    puts "   Points possible: #{possible || 'N/A'}"
    
    if submission
      score = submission['score']
      grade = submission['grade']
      workflow_state = submission['workflow_state']
      submitted_at = submission['submitted_at']
      
      puts "   Submission status: #{workflow_state}"
      
      if score
        percentage = possible ? (score / possible * 100).round(2) : 0
        puts "   Score: #{score}/#{possible} (#{percentage}%)"
        puts "   Grade: #{grade}" if grade
        
        # 统计
        if possible
          total_score += score
          total_possible += possible
          graded_count += 1
        end
      else
        puts "   Score: Not graded yet"
      end
      
      if submitted_at
        puts "   Submitted: #{submitted_at}"
      else
        puts "   Submitted: Not submitted"
      end
    else
      puts "   No submission info"
    end
    
    puts ""
  end
  
  if grades.length > 10
    puts "... and #{grades.length - 10} more assignments"
    puts ""
  end
  
  # 显示总分
  if graded_count > 0
    overall = (total_score / total_possible * 100).round(2)
    puts "=" * 60
    puts "Overall Score:"
    puts "  Total: #{total_score}/#{total_possible}"
    puts "  Percentage: #{overall}%"
    puts "  Graded: #{graded_count}/#{grades.length} assignments"
    puts "=" * 60
  end
else
  puts "Unexpected response"
end

puts "\nTest completed!"