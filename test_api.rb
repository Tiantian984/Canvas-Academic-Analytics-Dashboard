require 'dotenv/load'
require_relative 'lib/carmen_client'

token = ENV['CANVAS_TOKEN']
client = CarmenClient.new(token)

puts "=" * 60
puts "Canvas API Complete Function Test"
puts "=" * 60

# Test 1: User Information
puts "\n[Test 1] Get User Information"
profile = client.get_user_profile
if profile['name']
  puts "Name: #{profile['name']}"
  puts "Email: #{profile['primary_email']}"
else
  puts "Failed to retrieve"
end

# Test 2: Current Courses
puts "\n[Test 2] Get Current Semester Courses (AU24)"
courses = client.get_current_courses("AU24")
puts "Found #{courses.length} courses"
courses.each do |course|
  puts "   - #{course['name']}"
end

# Test 3: Upcoming Assignments
puts "\n[Test 3] Assignments Due in Next 7 Days"
upcoming = client.get_all_upcoming_assignments(7)
if upcoming.any?
  puts "Found #{upcoming.length} upcoming assignments"
  upcoming.first(5).each do |a|
    puts "   - #{a['name']}"
    puts "     Course: #{a['course_name']}"
    puts "     Due: #{a['due_at']}"
  end
else
  puts "No assignments due in next 7 days"
end

# Test 4: Latest Announcements
puts "\n[Test 4] Latest Announcements"
announcements = client.get_all_announcements(3)
if announcements.any?
  puts "Found #{announcements.length} announcements"
  announcements.first(3).each do |a|
    puts "   - #{a['title']}"
    puts "     Course: #{a['course_name']}"
  end
else
  puts "No new announcements"
end

# Test 5: Calendar Events
puts "\n[Test 5] Calendar Events for Next 30 Days"
events = client.get_calendar_events
if events.is_a?(Array) && events.any?
  puts "Found #{events.length} calendar events"
  events.first(5).each do |event|
    puts "   - #{event['title']}" if event['title']
  end
else
  puts "No calendar events"
end

puts "\n" + "=" * 60
puts "All tests completed!"
puts "=" * 60