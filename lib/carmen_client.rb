# lib/carmen_client.rb
require 'httparty'
require 'json'
require 'date'

class CarmenClient
  BASE_URL = "https://osu.instructure.com/api/v1"

  # Initialize client
  def initialize(token)
    @token = token
    @headers = {
      "Authorization" => "Bearer #{@token}"
    }
  end

  # User Related 
  
  # Get current user information
  def get_user_profile
    make_request("#{BASE_URL}/users/self/profile")
  end

  # Course Related
  
  # Get all courses
  def get_courses
    make_request("#{BASE_URL}/courses")
  end

  # Get current semester courses (only returns available status)
  def get_current_courses(semester_code = "AU24")
    courses = get_courses
    return [] unless courses.is_a?(Array)
    
    courses.select do |course|
      course['name'] && 
      !course['name'].empty? && 
      course['workflow_state'] == 'available' &&
      course['name'].include?(semester_code)
    end
  end

  # Get single course details
  def get_course(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}")
  end

  # Assignment Related
  
  # Get all assignments for a course
  def get_assignments(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments")
  end

  # Get single assignment details
  def get_assignment(course_id, assignment_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments/#{assignment_id}")
  end

  # Get upcoming assignments (within n days)
  def get_upcoming_assignments(course_id, days = 7)
    assignments = get_assignments(course_id)
    return [] unless assignments.is_a?(Array)
    
    now = DateTime.now
    future = now + days
    
    assignments.select do |assignment|
      if assignment['due_at']
        due_date = DateTime.parse(assignment['due_at'])
        due_date >= now && due_date <= future
      end
    end.sort_by { |a| a['due_at'] }
  end

  # Get all upcoming assignments from all courses
  def get_all_upcoming_assignments(days = 7)
    courses = get_current_courses
    all_assignments = []
    
    courses.each do |course|
      assignments = get_upcoming_assignments(course['id'], days)
      assignments.each do |assignment|
        assignment['course_name'] = course['name']
        assignment['course_id'] = course['id']
      end
      all_assignments.concat(assignments)
    end
    
    all_assignments.sort_by { |a| a['due_at'] }
  end

  # Grade Related 
  
  # Get course grades
  def get_grades(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments?include[]=submission")
  end

  # Get grade summary for all courses
  def get_all_grades
    courses = get_current_courses
    grades_summary = []
    
    courses.each do |course|
      grades = get_grades(course['id'])
      next unless grades.is_a?(Array)
      
      grades_summary << {
        'course_id' => course['id'],
        'course_name' => course['name'],
        'assignments' => grades.map do |assignment|
          {
            'name' => assignment['name'],
            'points_possible' => assignment['points_possible'],
            'score' => assignment.dig('submission', 'score'),
            'grade' => assignment.dig('submission', 'grade')
          }
        end
      }
    end
    
    grades_summary
  end

  # Announcement Related 
  
  # Get course announcements
  def get_announcements(course_id, limit = 10)
    make_request("#{BASE_URL}/courses/#{course_id}/discussion_topics?only_announcements=true&per_page=#{limit}")
  end

  # Get latest announcements from all courses
  def get_all_announcements(limit_per_course = 5)
    courses = get_current_courses
    all_announcements = []
    
    courses.each do |course|
      announcements = get_announcements(course['id'], limit_per_course)
      next unless announcements.is_a?(Array)
      
      announcements.each do |announcement|
        announcement['course_name'] = course['name']
        announcement['course_id'] = course['id']
      end
      all_announcements.concat(announcements)
    end
    
    all_announcements.sort_by { |a| a['posted_at'] }.reverse
  end

  # Module/Content Related 
  
  # Get course modules
  def get_modules(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/modules")
  end

  # Get module items
  def get_module_items(course_id, module_id)
    make_request("#{BASE_URL}/courses/#{course_id}/modules/#{module_id}/items")
  end

  # Calendar Related 
  
  # Get calendar events
  def get_calendar_events(start_date = nil, end_date = nil)
    start_date ||= Date.today.to_s
    end_date ||= (Date.today + 30).to_s
    
    make_request("#{BASE_URL}/calendar_events?start_date=#{start_date}&end_date=#{end_date}")
  end

  # File Related 
  
  # Get course file list
  def get_course_files(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/files")
  end

  # Search files
  def search_files(course_id, search_term)
    make_request("#{BASE_URL}/courses/#{course_id}/files?search_term=#{search_term}")
  end

  private

  # Unified request handling method
  def make_request(url)
    response = HTTParty.get(url, headers: @headers)
    
    # Error handling
    if response.code != 200
      return {
        'error' => true,
        'status' => response.code,
        'message' => response.message
      }
    end
    
    JSON.parse(response.body)
  rescue StandardError => e
    {
      'error' => true,
      'message' => e.message
    }
  end
end