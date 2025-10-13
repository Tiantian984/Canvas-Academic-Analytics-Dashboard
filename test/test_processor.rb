# test/test_processor.rb
$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))
require 'minitest/autorun'
require 'data_processor'

class TestProcessor_Slim < Minitest::Test
  # 1) Course Archive: Group by term + Average Score/GPA
  def test_build_archive_key_aggregations
    courses = [
      { id: 1, name: 'Foundations II', course_code:'CSE-2331', term_id:269,
        start_at:'2024-08-26T00:00:00Z', final_grade:'A', current_score:93.333 },
      { id: 2, name: 'Linear Algebra', course_code:'MATH-2568', term_id:269,
        start_at:'2024-08-27T00:00:00Z', final_grade:'B+', current_score:nil },
      { id: 3, name: 'SP25 Stats', course_code:'STAT-3202', term_id:270,
        start_at:'2025-01-06T00:00:00Z', final_grade:'C-', current_score:71.49 }
    ]
    term_map = { 269 => 'AU24', 270 => 'SP25' }

    a = Processor.build_archive(courses, term_id_map: term_map, rounding: 2)

    # summary
    assert_equal 3, a[:summary][:total_courses]
    assert_in_delta ((93.333 + 71.49)/2.0).round(2), a[:summary][:avg_score]
    assert_in_delta ((4.0 + 3.3 + 1.7)/3.0).round(2), a[:summary][:avg_gpa]

    # terms
    au24 = a[:terms].find{|t| t[:term_name]=='AU24'}
    sp25 = a[:terms].find{|t| t[:term_name]=='SP25'}
    assert au24 && sp25
    assert_in_delta 93.33, au24[:term_avg]      # nil scores should be ignored
    assert_in_delta 71.49, sp25[:term_avg]
  end

  #  2) Instructor Archive: Handle 403 forbidden + key counts 
  def test_build_instructors_archive_key_counts
    courses = [
      { id:1, name:'AU24 CSE 3901' },
      { id:2, name:'SP25 STAT 3202' },
      { id:3, name:'AU24 HIST 1111' }
    ]
    instructors_by_course = {
      1 => [
        { id:10, user_id:100, html_url:'u1', user:{ id:100, name:'A', short_name:'A (a.1)'} },
        { id:11, user_id:101, html_url:'u2', user:{ id:101, name:'B', short_name:'B (b.1)'} }
      ],
      2 => { error:true, status:403, message:'Forbidden' },
      3 => []
    }

    a = Processor.build_instructors_archive(courses: courses, instructors_by_course: instructors_by_course)
    sum = a[:summary]

    assert_equal 3, sum[:courses_total]
    assert_equal 1, sum[:courses_forbidden]         
    assert_equal 1, sum[:courses_with_instructors]  
    assert_equal 2, sum[:instructors_total]         

    sp25 = a[:terms].find{|t| t[:term_name]=='SP25'}
    c2 = sp25[:courses].find{|c| c[:course_id]==2}
    assert c2[:forbidden]
  end

  # 3) Assignment Archive: due within 7 days, overdue, graded rate, upcoming
  def test_build_assignments_archive_core_metrics
    now = Time.utc(2025,10,13,12,0,0)
    courses = [
      { id: 1, name:'AU24 CSE 3901' },
      { id: 2, name:'SP25 STAT 3202' }
    ]
    grades_map = {
      1 => [
        # Due in 3 days -> counted as due_7d & upcoming
        {
          id:101, name:'HW1', due_at:(now + 3*24*3600).iso8601,
          points_possible: 100, grading_type:'points',
          submission: { id:9001, workflow_state:'submitted', score:nil, grade:nil, submitted_at:nil, late:false, missing:false }
        },
        # Due yesterday and not submitted -> overdue
        {
          id:102, name:'Quiz1', due_at:(now - 1*24*3600).iso8601,
          points_possible: 10, grading_type:'points',
          submission: { id:9002, workflow_state:'unsubmitted', score:nil, grade:nil, submitted_at:nil, late:nil, missing:nil }
        },
        # Already graded
        {
          id:103, name:'Lab1', due_at:(now - 5*24*3600).iso8601,
          points_possible: 20, grading_type:'points',
          submission: { id:9003, workflow_state:'graded', score:18, grade:'90%', submitted_at:(now - 5*24*3600).iso8601, late:false, missing:false }
        }
      ],
      2 => [
        # Due in 20 days -> not within 7 days
        {
          id:201, name:'Proj A', due_at:(now + 20*24*3600).iso8601,
          points_possible: 100, grading_type:'points',
          submission: { id:9101, workflow_state:'submitted', score:nil, grade:nil, submitted_at:nil, late:false, missing:false }
        },
        # Marked as missing (even if future due date, should be counted as overdue/problematic)
        {
          id:202, name:'CheckIn', due_at:(now + 2*24*3600).iso8601,
          points_possible: 5, grading_type:'points',
          submission: { id:9102, workflow_state:'submitted', score:nil, grade:nil, submitted_at:nil, late:nil, missing:true }
        }
      ]
    }

    Time.stub(:now, now) do
      out = Processor.build_assignments_archive(
        courses: courses, grades_map: grades_map, days: 7, upcoming_limit: 2, rounding: 1
      )
      sum = out[:summary]

      # Total assignments
      assert_equal 5, sum[:total_assignments]
      # Due within 7 days: HW1 + CheckIn
      assert_equal 2, sum[:due_7d]
      # Overdue: Quiz1 (past unsubmitted) + CheckIn (missing=true takes priority)
      assert_equal 2, sum[:overdue]
      # Graded rate: 1/5 = 20%
      assert_in_delta 20.0, sum[:graded_rate]
      # Average graded score: only Lab1=18
      assert_in_delta 18.0, sum[:avg_assignment_score]

      # upcoming should include HW1 and CheckIn (in their respective terms)
      au24 = out[:terms].find{|t| t[:term_name]=='AU24'}
      sp25 = out[:terms].find{|t| t[:term_name]=='SP25'}
      assert au24[:upcoming].any?{|x| x[:name]=='HW1'}
      assert sp25[:upcoming].any?{|x| x[:name]=='CheckIn'}

      # Per-course stats (check one key metric)
      c_au = au24[:courses].find{|c| c[:course_id]==1}
      assert_in_delta 18.0, c_au[:stats][:avg_score]
    end
  end
end
