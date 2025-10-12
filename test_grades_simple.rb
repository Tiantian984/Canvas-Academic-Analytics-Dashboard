require 'dotenv/load'
require_relative 'lib/carmen_client'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "Getting all grades..."
puts ""

grades = client.get_all_grades

if grades.empty?
  puts "No grades found"
  exit
end

puts "Found grades for #{grades.length} courses"
puts ""

grades.each do |course|
  puts "Course: #{course['course_name']}"
  puts "-" * 60
  
  assignments = course['assignments']
  
  if assignments.empty?
    puts "  No assignments"
  else
    assignments.first(5).each do |assignment|
      score = assignment['score'] || 'Not graded'
      possible = assignment['points_possible'] || 'N/A'
      puts "  #{assignment['name']}: #{score}/#{possible}"
    end
    
    if assignments.length > 5
      puts "  ... and #{assignments.length - 5} more"
    end
  end
  
  puts ""
end

puts "Test completed!"