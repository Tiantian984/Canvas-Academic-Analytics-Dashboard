require 'dotenv/load'

puts "=" * 50
puts "Token Loading Check"
puts "=" * 50

# Check .env file
puts "\n1. Check .env file:"
if File.exist?('.env')
  puts ".env file exists"
  puts "File path: #{File.expand_path('.env')}"
  puts "File content:"
  puts File.read('.env')
else
  puts ".env file does not exist"
end

# Check environment variable
puts "\n2. Check environment variable:"
token = ENV['CANVAS_TOKEN']
if token.nil? || token.empty?
  puts "CANVAS_TOKEN not loaded into environment variable"
else
  puts "CANVAS_TOKEN loaded"
  puts "Token prefix: #{token[0..10]}..."
  puts "Token length: #{token.length}"
end

puts "\n" + "=" * 50