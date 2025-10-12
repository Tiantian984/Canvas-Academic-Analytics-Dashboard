require 'dotenv/load'
require_relative 'lib/carmen_client'

client = CarmenClient.new(ENV['CANVAS_TOKEN'])

puts "=" * 70
puts "Testing Official Canvas Grades"
puts "=" * 70

# 获取所有 AU24 课程
courses = client.get_current_courses("AU24")

if courses.empty?
  puts "\n❌ No AU24 courses found"
  exit
end

puts "\nFound #{courses.length} AU24 courses"
puts ""

# 测试每门课程
courses.each do |course|
  puts "\n" + "=" * 70
  puts "Course: #{course['name']}"
  puts "Course ID: #{course['id']}"
  puts "-" * 70
  
  # 获取官方成绩
  puts "\n[Official Canvas Grade]"
  official = client.get_course_final_grade(course['id'])
  
  if official
    puts "  Current Score: #{official['current_score']}%"
    puts "  Current Grade: #{official['current_grade']}"
    puts "  Final Score: #{official['final_score']}%"
    puts "  Final Grade: #{official['final_grade']}"
    
    if official['unposted_current_score']
      puts "  Unposted Score: #{official['unposted_current_score']}%"
      puts "  Unposted Grade: #{official['unposted_current_grade']}"
    end
  else
    puts "  ❌ No official grade available"
  end
  
  # 获取我们计算的成绩汇总
  puts "\n[Our Grade Summary (using official grade)]"
  summary = client.get_course_grade_summary(course['id'])
  
  if summary
    puts "  Percentage: #{summary['percentage']}%"
    puts "  Letter Grade: #{summary['letter_grade']}"
    puts "  GPA: #{summary['gpa']}"
    
    if summary['total_score']
      puts "  (Manual calc: #{summary['total_score']}/#{summary['total_possible']})"
    end
  else
    puts "  ❌ No grade summary available"
  end
  
  puts ""
end

# 测试学期统计
puts "\n" + "=" * 70
puts "Semester Statistics (using official grades)"
puts "=" * 70

semester_grades = client.get_grades_by_semester

semester_grades.keys.sort.reverse.each do |semester|
  data = semester_grades[semester]
  
  puts "\n#{semester}"
  puts "  Term GPA: #{data['term_gpa']}"
  puts "  Term Avg Score: #{data['term_avg_score']}%"
  puts "  Courses: #{data['course_count']}"
  puts ""
  
  if data['courses'].any?
    data['courses'].each do |course|
      puts "  • #{course['course_code']}"
      puts "    Grade: #{course['grade']} | Score: #{course['score']}% | GPA: #{course['gpa']}"
    end
  end
end

# 总体统计
puts "\n" + "=" * 70
puts "Overall Statistics"
puts "=" * 70

stats = client.get_overall_statistics
puts "\nTotal Courses: #{stats['total_courses']}"
puts "Average GPA: #{stats['avg_gpa']}"
puts "Average Score: #{stats['avg_score']}%"
puts "Semesters: #{stats['semesters'].join(', ')}"

puts "\n" + "=" * 70
puts "Test completed!"
puts "=" * 70