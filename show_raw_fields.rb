require 'dotenv/load'
require_relative 'lib/carmen_client2'
require 'json'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "=" * 80
puts "RAW DATA FIELDS FROM CANVAS API"
puts "=" * 80

# ==================== 1. User Profile ====================
puts "\n📋 1. get_user_profile()"
puts "-" * 80

profile = client.get_user_profile
if profile && !profile['error']
  puts "\nAvailable Fields:"
  profile.keys.each do |key|
    value = profile[key]
    sample = value.to_s.length > 50 ? value.to_s[0..50] + "..." : value.to_s
    puts "  • #{key} (#{value.class}) = #{sample}"
  end
  
  puts "\nFull Sample (first record):"
  puts JSON.pretty_generate(profile)
end

# ==================== 2. Courses ====================
puts "\n\n📚 2. get_courses()"
puts "-" * 80

courses = client.get_courses
if courses.is_a?(Array) && courses.any?
  puts "\nTotal courses: #{courses.length}"
  puts "\nAvailable Fields (from first course):"
  
  sample_course = courses.first
  sample_course.keys.sort.each do |key|
    value = sample_course[key]
    sample = value.to_s.length > 50 ? value.to_s[0..50] + "..." : value.to_s
    puts "  • #{key} (#{value.class}) = #{sample}"
  end
  
  puts "\nFull Sample (first course):"
  puts JSON.pretty_generate(sample_course)
end

# ==================== 3. Assignments ====================
puts "\n\n📝 3. get_assignments(course_id)"
puts "-" * 80

if courses.any?
  course_id = courses.first['id']
  assignments = client.get_assignments(course_id)
  
  if assignments.is_a?(Array) && assignments.any?
    puts "\nTotal assignments in first course: #{assignments.length}"
    puts "\nAvailable Fields (from first assignment):"
    
    sample_assignment = assignments.first
    sample_assignment.keys.sort.each do |key|
      value = sample_assignment[key]
      sample = value.to_s.length > 50 ? value.to_s[0..50] + "..." : value.to_s
      puts "  • #{key} (#{value.class}) = #{sample}"
    end
    
    puts "\nFull Sample (first assignment):"
    puts JSON.pretty_generate(sample_assignment)
  end
end

# ==================== 4. Grades (Most Important) ====================
puts "\n\n🎓 4. get_grades(course_id) - WITH SUBMISSIONS"
puts "-" * 80

if courses.any?
  course_id = courses.first['id']
  grades = client.get_grades(course_id)
  
  if grades.is_a?(Array) && grades.any?
    puts "\nTotal graded items: #{grades.length}"
    puts "\nAvailable Fields (from first graded assignment):"
    
    sample_grade = grades.first
    sample_grade.keys.sort.each do |key|
      value = sample_grade[key]
      sample = value.to_s.length > 50 ? value.to_s[0..50] + "..." : value.to_s
      puts "  • #{key} (#{value.class}) = #{sample}"
    end
    
    # 特别显示 submission 字段
    if sample_grade['submission']
      puts "\n  📌 IMPORTANT: submission object fields:"
      sample_grade['submission'].keys.sort.each do |key|
        value = sample_grade['submission'][key]
        sample = value.to_s.length > 30 ? value.to_s[0..30] + "..." : value.to_s
        puts "     • submission.#{key} (#{value.class}) = #{sample}"
      end
    end
    
    puts "\nFull Sample (first grade with submission):"
    puts JSON.pretty_generate(sample_grade)
  end
end

# ==================== 5. Enrollments ====================
puts "\n\n👤 5. get_enrollments(course_id)"
puts "-" * 80

if courses.any?
  course_id = courses.first['id']
  enrollments = client.get_enrollments(course_id)
  
  if enrollments.is_a?(Array) && enrollments.any?
    puts "\nEnrollments found: #{enrollments.length}"
    puts "\nAvailable Fields (from first enrollment):"
    
    sample_enrollment = enrollments.first
    sample_enrollment.keys.sort.each do |key|
      value = sample_enrollment[key]
      sample = value.to_s.length > 50 ? value.to_s[0..50] + "..." : value.to_s
      puts "  • #{key} (#{value.class}) = #{sample}"
    end
    
    # 特别显示 grades 字段
    if sample_enrollment['grades']
      puts "\n  📌 IMPORTANT: grades object fields (Canvas calculated):"
      sample_enrollment['grades'].keys.sort.each do |key|
        value = sample_enrollment['grades'][key]
        puts "     • grades.#{key} (#{value.class}) = #{value}"
      end
    end
    
    puts "\nFull Sample (first enrollment):"
    puts JSON.pretty_generate(sample_enrollment)
  end
end

# ==================== 6. Announcements ====================
puts "\n\n📢 6. get_announcements(course_id)"
puts "-" * 80

if courses.any?
  course_id = courses.first['id']
  announcements = client.get_announcements(course_id, 1)
  
  if announcements.is_a?(Array) && announcements.any?
    puts "\nAvailable Fields (from first announcement):"
    
    sample = announcements.first
    sample.keys.sort.each do |key|
      value = sample[key]
      sample_val = value.to_s.length > 50 ? value.to_s[0..50] + "..." : value.to_s
      puts "  • #{key} (#{value.class}) = #{sample_val}"
    end
  end
end

puts "\n" + "=" * 80
puts "Field inspection completed!"
puts "=" * 80