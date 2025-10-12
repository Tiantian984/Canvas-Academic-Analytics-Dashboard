require 'dotenv/load'
require_relative 'lib/carmen_client'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

# 直接指定你想查的课程 ID
# 比如 CSE 2231 的 ID
course_id = 169843  # 改成你实际的课程 ID

puts "Testing course ID: #{course_id}"

# 先看课程信息
course = client.get_course(course_id)
puts "Course: #{course['name']}"
puts ""

# 获取作业
assignments = client.get_assignments(course_id)
puts "Found #{assignments.length} assignments:"
assignments.first(5).each do |a|
  puts "- #{a['name']}"
  puts "  Due: #{a['due_at']}"
  puts "  Created: #{a['created_at']}"
end

puts "\n" + "=" * 30

# 获取成绩
grades = client.get_grades(course_id)
puts "\nGrades with submissions:"
grades.first(5).each do |g|
  puts "- #{g['name']}"
  if g['submission']
    puts "  Score: #{g['submission']['score']}"
    puts "  Submitted: #{g['submission']['submitted_at']}"
  end
end