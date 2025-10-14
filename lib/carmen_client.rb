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

  # ==================== User Related ====================
  
  # Get the current user's profile
  def get_user_profile
    make_request("#{BASE_URL}/users/self/profile")
  end

  # ==================== Course Related ====================
  
  # Get all courses (including past ones)
  def get_courses
    make_request("#{BASE_URL}/courses")
  end

  # Get currently active courses filtered by semester code (default: AU24)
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

  # Get a specific course by ID
  def get_course(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}")
  end

    # ==================== Instructor Related ====================
  
  # Get all instructors (teachers) for a specific course
  def get_course_instructors(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/enrollments?type[]=TeacherEnrollment&include[]=user")
  end

  # Get all teaching assistants for a specific course
  def get_course_tas(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/enrollments?type[]=TaEnrollment&include[]=user")
  end

  # Get user profile by user ID
  def get_user(user_id)
    make_request("#{BASE_URL}/users/#{user_id}")
  end

  # Get user profile with more details
  def get_user_profile_by_id(user_id)
    make_request("#{BASE_URL}/users/#{user_id}/profile")
  end

  # ==================== Assignment Related ====================
  
  # Get all assignments for a specific course
  def get_assignments(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments?include[]=submission")
  end

  # Get a specific assignment by course ID and assignment ID
  def get_assignment(course_id, assignment_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments/#{assignment_id}")
  end

  # Get upcoming assignments for a specific course within the next N days (default: 7)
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

  # Get upcoming assignments 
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

  # Wrote a few more below, but they might not all be used in the final version. Just in case

  # ==================== Announcement Related ====================

  # Get announcements for a specific course
  def get_announcements(course_id, limit = 10)
    make_request("#{BASE_URL}/courses/#{course_id}/discussion_topics?only_announcements=true&per_page=#{limit}")
  end

  # Get all announcements from all current courses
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

  # Just in case
  # ==================== Module Related ====================
  
  # Get modules for a specific course
  def get_modules(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/modules")
  end

  # Get items within a specific module
  def get_module_items(course_id, module_id)
    make_request("#{BASE_URL}/courses/#{course_id}/modules/#{module_id}/items")
  end

  # ==================== Calendar Related ====================
  
  # Get calendar events within a date range
  def get_calendar_events(start_date = nil, end_date = nil)
    start_date ||= Date.today.to_s
    end_date ||= (Date.today + 30).to_s
    
    make_request("#{BASE_URL}/calendar_events?start_date=#{start_date}&end_date=#{end_date}")
  end

  # ==================== File Related ====================
  
  # Get files for a specific course
  def get_course_files(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/files")
  end

  # Search for files in a specific course
  def search_files(course_id, search_term)
    make_request("#{BASE_URL}/courses/#{course_id}/files?search_term=#{search_term}")
  end

   def get_current_courses(semester_code = nil)
  url = "#{BASE_URL}/courses?enrollment_state=active&include[]=total_scores&per_page=50"
  res = make_request(url)
  return [] unless res.is_a?(Array)

  res.select do |course|
    ok = course['name'].to_s != '' && course['workflow_state'] == 'available'
    ok &&= course['name'].include?(semester_code) if semester_code.to_s != ''
    ok
  end.map do |c|
    enr = c['enrollments'].is_a?(Array) ? c['enrollments'].first : nil
    g = enr && enr['grades'].is_a?(Hash) ? enr['grades'] : {}
    c.merge(
      'final_grade'   => g['current_grade'],   # maybe nil
      'current_score' => g['current_score']    # maybe nil
    )
  end
rescue => _
  []
end

def get_current_courses_with_scores(semester_code = nil)
  base = get_current_courses(nil)
  base = [] unless base.is_a?(Array)
  filtered = base.select { |c|
    ok = c['name'].to_s != '' && c['workflow_state'] == 'available'
    ok &&= c['name'].include?(semester_code) if semester_code.to_s != ''
    ok
  }
  filtered.map do |c|
    cid = c['id']
    enr = make_request("#{BASE_URL}/courses/#{cid}/enrollments?type[]=StudentEnrollment&include[]=total_scores&user_id=self")
    g = (enr.is_a?(Array) && enr.first && enr.first['grades'].is_a?(Hash)) ? enr.first['grades'] : {}
    c.merge('final_grade' => g['current_grade'], 'current_score' => g['current_score'])
  end
rescue
  []
end

  private

  # Unified request handling
  def make_request(url)
    response = HTTParty.get(url, headers: @headers)
    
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
