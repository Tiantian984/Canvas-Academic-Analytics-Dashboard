# test/test_carmen_live.rb
require 'dotenv/load'
$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))
require 'carmen_client'
require 'pp'

token = ENV['CANVAS_TOKEN']
abort("Please specify CANVAS_TOKEN=your_token in the .env file") if token.to_s.strip.empty?

client = CarmenClient.new(token)

puts "\n[1] Current user information"
profile = client.get_user_profile
if profile.is_a?(Hash) && profile['name']
  puts "Successfully connected to the Canvas API"
  puts "User: #{profile['name']}"
else
  pp profile
end

puts "\n[2] Current course list (with grades)"
courses = client.get_current_courses_with_scores(nil)
if courses.is_a?(Array)
  puts "Total #{courses.size} courses:"
  courses.first(5).each do |c|
    puts "- #{c['name']} | Final: #{c['final_grade'] || '—'} | Score: #{c['current_score'] || '—'}"
  end
else
  pp courses
end

if courses.any?
  first_id = courses.first['id']
  puts "\n[3] First few assignments for course #{courses.first['name']}"
  assignments = client.get_assignments(first_id)
  if assignments.is_a?(Array)
    assignments.first(3).each do |a|
      puts "- #{a['name']} (due: #{a['due_at']})"
    end
  else
    pp assignments
  end
end

puts "\nCarmenClient live test completed!"
