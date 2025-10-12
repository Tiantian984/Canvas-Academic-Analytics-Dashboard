require_relative 'lib/carmen_client'
require 'dotenv/load'

# Check token first
token = ENV['CANVAS_TOKEN']
if token.nil? || token.empty?
  puts "Token not loaded! Please check .env file"
  exit
end

puts "Token loaded: #{token[0..10]}..."

client = CarmenClient.new(token)

puts "\nTest starting..."
puts "=" * 50

# Test getting all courses
puts "\n1. Testing get_courses (all courses):"
all_courses = client.get_courses

if all_courses.is_a?(Hash) && all_courses['error']
  puts "Error: #{all_courses['message']}"
  exit
elsif all_courses.is_a?(Array)
  puts "Successfully retrieved #{all_courses.length} courses"
  
  # Display first 5 courses
  all_courses.first(5).each do |course|
    name = course['name'] || '(no name)'
    state = course['workflow_state'] || '(no status)'
    puts "  - #{name} [Status: #{state}]"
  end
else
  puts "Unknown response type: #{all_courses.class}"
  puts all_courses.inspect
end

# Test filtered courses
puts "\n2. Testing get_current_courses('AU24'):"
current_courses = client.get_current_courses("AU24")

puts "Filtered course count: #{current_courses.length}"

if current_courses.empty?
  puts "No AU24 courses found"
  puts "\nChecking all course names:"
  all_courses.each do |course|
    name = course['name']
    if name && name.is_a?(String) && name.include?('AU24')
      puts "  √Found: #{name}"
    end
  end
else
  current_courses.first(3).each do |course|
    puts "  - #{course['name']}"
  end
end

puts "\n" + "=" * 50
puts "Test completed"