require 'sinatra'
require 'dotenv/load'
require_relative './lib/carmen_client'
require 'fileutils'


set :port, 4567

# Initialize CarmenClient
client = CarmenClient.new(ENV['CANVAS_TOKEN'])

# Endpoint: Get current courses
get '/api/courses' do
  content_type :json
  client.get_current_courses.to_json
end

# Endpoint: Get upcoming assignments
get '/api/assignments/upcoming' do
  content_type :json
  client.get_all_upcoming_assignments(7).to_json
end

# Endpoint: Get announcements
get '/api/announcements' do
  content_type :json
  client.get_all_announcements(5).to_json
end