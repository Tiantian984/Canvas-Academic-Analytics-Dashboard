# test/test_carmen_client.rb
$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))
require 'minitest/autorun'
require 'json'
require 'net/http'
require_relative '../lib/carmen_client'

class CarmenClientFake < CarmenClient
  def make_request(url)
    case url
    when %r{/courses\?enrollment_state=active}
      # This is the course list for get_current_courses / get_current_courses_with_scores
      [
        {
          'id' => 101,
          'name' => 'AU25 CSE 3901',
          'workflow_state' => 'available',
          'enrollments' => [
            { 'grades' => { 'current_grade' => 'A', 'current_score' => 93.5 } }
          ]
        },
        {
          'id' => 102,
          'name' => 'SP25 MATH 1151',
          'workflow_state' => 'available',
          'enrollments' => [
            { 'grades' => { 'current_grade' => 'B+', 'current_score' => 88.0 } }
          ]
        },
        {
          'id' => 103,
          'name' => 'AU25 PHYSICS 1250',
          'workflow_state' => 'unpublished',
          'enrollments' => [
            { 'grades' => { 'current_grade' => 'A-', 'current_score' => 91.0 } }
          ]
        }
      ]
    when %r{/courses/101/enrollments\?type\[\]=StudentEnrollment}
      # get_current_courses_with_scores will make another call per course to enrollments for total scores
      [
        { 'grades' => { 'current_grade' => 'A-', 'current_score' => 91.2 } }
      ]
    when %r{/courses/102/enrollments\?type\[\]=StudentEnrollment}
      [
        { 'grades' => { 'current_grade' => 'B', 'current_score' => 85.0 } }
      ]
    when %r{/courses/103/enrollments\?type\[\]=StudentEnrollment}
      [
        { 'grades' => { 'current_grade' => 'A', 'current_score' => 95.0 } }
      ]
    when %r{/courses/101$}
      { 'id' => 101, 'name' => 'AU25 CSE 3901', 'workflow_state' => 'available' }
    when %r{/courses/101/assignments\?include\[\]=submission}
      [
        {
          'id' => 9001,
          'name' => 'HW1',
          'points_possible' => 100,
          'due_at' => '2025-10-20T23:59:00Z',
          'submission' => { 'score' => 95, 'workflow_state' => 'graded' }
        },
        {
          'id' => 9002,
          'name' => 'Project Milestone',
          'points_possible' => 50,
          'due_at' => '2025-10-25T23:59:00Z',
          'submission' => { 'score' => nil, 'workflow_state' => 'unsubmitted' }
        }
      ]
    when %r{/403$}
      { 'error' => true, 'status' => 403, 'message' => 'Forbidden' }
    else
      { 'error' => true, 'status' => 500, 'message' => 'Internal Server Error' }
    end
  end
end

class TestCarmenClient < Minitest::Test
  def setup
    @client = CarmenClientFake.new('fake')
  end

  # --- get_current_courses: only filters courses that are available and include the term code, and merges grades from enrollments ---
  def test_get_current_courses_filters_and_merges_grades
    list = @client.get_current_courses('AU25')
    # Only available courses whose names contain AU25: should only include 101 (103 is unpublished)
    assert_equal 1, list.size
    c = list.first
    assert_equal 'AU25 CSE 3901', c['name']
    # Should merge grades from the course object's own enrollments
    assert_in_delta 93.5, c['current_score'], 1e-6
    assert_equal 'A', c['final_grade']
  end

  # --- get_current_courses_with_scores: based on the previous result, call enrollments again to override grades ---
  def test_get_current_courses_with_scores_overrides_grades
    list = @client.get_current_courses_with_scores('AU25')
    assert_equal 1, list.size
    c = list.first
    # The override from the second enrollments call (A-/91.2)
    assert_in_delta 91.2, c['current_score'], 1e-6
    assert_equal 'A-', c['final_grade']
  end

  # --- get_course: /api/assignments in main first queries the course title ---
  def test_get_course_returns_hash
    course = @client.get_course(101)
    assert_kind_of Hash, course
    assert_equal 'AU25 CSE 3901', course['name']
  end

  # --- get_assignments: /api/assignments in main must include the submission field ---
  def test_get_assignments_includes_submission
    arr = @client.get_assignments(101)
    assert_kind_of Array, arr
    assert_equal 2, arr.size
    hw1 = arr.find { |a| a['name'] == 'HW1' }
    refute_nil hw1
    assert_equal 100, hw1['points_possible']
    assert_equal 'graded', hw1.dig('submission', 'workflow_state')
    assert_equal 95, hw1.dig('submission', 'score')
  end

  # --- Error handling retained ---
  def test_make_request_handles_403_error
    res = @client.send(:make_request, "https://osu.instructure.com/api/v1/403")
    assert_equal true, res['error']
    assert_equal 403, res['status']
    assert_match(/Forbidden/, res['message'])
  end

  def test_make_request_handles_500_error
    res = @client.send(:make_request, "https://osu.instructure.com/api/v1/fake500")
    assert_equal true, res['error']
    assert_equal 500, res['status']
  end
end
