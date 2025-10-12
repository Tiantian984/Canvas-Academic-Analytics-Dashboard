require_relative 'lib/carmen_client'

token = ENV['CANVAS_TOKEN']

if token.nil? || token.empty?
  puts "Error: Token not loaded"
  exit
end

client = CarmenClient.new(token)

puts "Current Semester Courses:"

courses = client.get_courses

# Check for errors
if courses.is_a?(Hash) && courses['errors']
  puts "API Error:"
  courses['errors'].each do |error|
    puts "  - #{error['message']}"
  end
  exit
end

# Filter and display courses
if courses.is_a?(Array)
  # Filter: only show courses with names and available status
  active_courses = courses.select do |course| 
    course['name'] && !course['name'].empty? && course['workflow_state'] == 'available'
  end
  
  # Further filter: only show current semester (AU24 or SP25)
  current_semester_courses = active_courses.select do |course|
    course['name'].match?(/AU24|SP25/)  # Adjust semester codes as needed
  end
  
  puts "Found #{current_semester_courses.length} current semester courses\n\n"
  
  current_semester_courses.each do |course|
    puts "#{course['name']}"
    puts "Status: #{course['workflow_state']}"
    puts "ID: #{course['id']}"
    puts ""
  end
else
  puts " Returned data format is not an array"
  puts courses.inspect
end