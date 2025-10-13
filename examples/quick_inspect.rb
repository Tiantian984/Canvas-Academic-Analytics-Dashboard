require 'dotenv/load'
require_relative '../lib/carmen_client'
require 'json'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

# Select the method you want to view
puts "Which method do you want to inspect?"
puts "1. get_user_profile"
puts "2. get_current_courses"
puts "3. get_grades_by_semester"
puts "4. get_overall_statistics"
puts "5. get_course_grade_summary"
puts "6. get_all_upcoming_assignments"
puts "7. get_all_announcements"
puts ""
print "Enter number (1-7): "

choice = gets.chomp.to_i

data = case choice
when 1
  client.get_user_profile
when 2
  client.get_current_courses("AU24")
when 3
  client.get_grades_by_semester
when 4
  client.get_overall_statistics
when 5
  courses = client.get_current_courses("AU24")
  courses.any? ? client.get_course_grade_summary(courses.first['id']) : nil
when 6
  client.get_all_upcoming_assignments(7)
when 7
  client.get_all_announcements(5)
else
  puts "Invalid choice"
  exit
end

puts "\n" + "=" * 70
puts "Data Structure:"
puts "=" * 70
puts JSON.pretty_generate(data)
puts ""
puts "Type: #{data.class}"
puts "Keys/Fields: #{data.is_a?(Hash) ? data.keys : 'N/A (Array)'}"