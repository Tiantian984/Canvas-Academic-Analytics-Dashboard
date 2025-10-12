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
  
  def get_user_profile
    make_request("#{BASE_URL}/users/self/profile")
  end

  # ==================== Course Related ====================
  
  def get_courses
    make_request("#{BASE_URL}/courses")
  end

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

  def get_course(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}")
  end

  # ==================== Assignment Related ====================
  
  def get_assignments(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments")
  end

  def get_assignment(course_id, assignment_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments/#{assignment_id}")
  end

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

  # ==================== Grade Related (仅原始数据) ====================
  
  # 获取单门课程的成绩原始数据
  def get_grades(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/assignments?include[]=submission")
  end

  # 获取所有当前课程的成绩原始数据
  def get_all_grades
    courses = get_current_courses
    grades_data = []
    
    courses.each do |course|
      grades = get_grades(course['id'])
      next unless grades.is_a?(Array)
      
      # 只返回原始数据，添加课程信息便于识别
      grades_data << {
        'course_id' => course['id'],
        'course_name' => course['name'],
        'assignments' => grades  # 保留完整的原始作业和提交数据
      }
    end
    
    grades_data
  end

  # 获取所有学期的课程（不分组，只过滤）
  def get_all_semesters_courses
    courses = get_courses
    return [] unless courses.is_a?(Array)
    
    courses.select do |course|
      course['name'] && 
      !course['name'].empty? && 
      course['workflow_state'] == 'available'
    end
  end

  # 获取所有课程的成绩原始数据（包括历史学期）
  def get_all_courses_grades
    courses = get_all_semesters_courses
    grades_data = []
    
    courses.each do |course|
      grades = get_grades(course['id'])
      next unless grades.is_a?(Array)
      
      grades_data << {
        'course_id' => course['id'],
        'course_name' => course['name'],
        'assignments' => grades
      }
    end
    
    grades_data
  end

  # 获取单个作业的提交详情
  def get_submission(course_id, assignment_id, user_id = 'self')
    make_request("#{BASE_URL}/courses/#{course_id}/assignments/#{assignment_id}/submissions/#{user_id}")
  end

  # 获取课程的成绩簿数据（如果有权限）
  def get_gradebook_history(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/gradebook_history/feed")
  end

  # ==================== Announcement Related ====================
  
  def get_announcements(course_id, limit = 10)
    make_request("#{BASE_URL}/courses/#{course_id}/discussion_topics?only_announcements=true&per_page=#{limit}")
  end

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

  # ==================== Module Related ====================
  
  def get_modules(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/modules")
  end

  def get_module_items(course_id, module_id)
    make_request("#{BASE_URL}/courses/#{course_id}/modules/#{module_id}/items")
  end

  # ==================== Calendar Related ====================
  
  def get_calendar_events(start_date = nil, end_date = nil)
    start_date ||= Date.today.to_s
    end_date ||= (Date.today + 30).to_s
    
    make_request("#{BASE_URL}/calendar_events?start_date=#{start_date}&end_date=#{end_date}")
  end

  # ==================== File Related ====================
  
  def get_course_files(course_id)
    make_request("#{BASE_URL}/courses/#{course_id}/files")
  end

  def search_files(course_id, search_term)
    make_request("#{BASE_URL}/courses/#{course_id}/files?search_term=#{search_term}")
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