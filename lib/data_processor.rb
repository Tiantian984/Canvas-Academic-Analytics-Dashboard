# lib/data_processor.rb
# target output structure for COURSES：
# {
#   summary: { total_courses:, avg_score:, avg_gpa: },
#   terms: [
#     {
#       term_name: String,
#       courses: [ { name:, grade:, gpa:, score: }, ... ],
#       term_avg: Float?,
#       term_gpa: Float?
#     }
#   ]
# }
#
# illustrate:
# - Only "pure data processing": no printing, no file writing, no I/O.
# - Input is the "course array" provided by Student1 (each element contains id/name/course_code/term_id/start_at/final_grade/current_score).
# - The output is a data structure that Student3 can render directly.
# - term_id_map: { 266 => "AU23", 269 => "AU24", ... }

require 'time'

module Processor
  LETTER_TO_GPA = {
    "A"  => 4.0, "A-" => 3.7,
    "B+" => 3.3, "B"  => 3.0, "B-" => 2.7,
    "C+" => 2.3, "C"  => 2.0, "C-" => 1.7,
    "D+" => 1.3, "D"  => 1.0,
    "E"  => 0.0, "F"  => 0.0
  }.freeze

  # Courses: main entrance

  def self.build_archive(courses, term_id_map: {}, rounding: 1)
    # 1) Unify and standardize each course record
    normalized = courses.map { |c| normalize_course(c) }

    # 2) Group by semester name
    grouped = normalized.group_by { |c| term_name_for(c, term_id_map) }

    # 3) Semester sorting: by earliest start_at of the term (nil goes first)
    term_order = grouped.keys.sort_by do |term|
      first_time = grouped[term].map { |c| c[:start_time] }.compact.min
      [ first_time || Time.at(0), term.to_s ]
    end

    # 4) Term payloads
    terms = term_order.map do |term_name|
      courses_in_term = grouped[term_name]

      # Sort inside term: course_code -> name
      courses_sorted = courses_in_term.sort_by { |c| [c[:course_code].to_s, c[:name].to_s] }

      rows = courses_sorted.map do |c|
        {
          name:  c[:name],
          grade: c[:final_grade],
          gpa:   c[:gpa_value],
          score: c[:current_score],
          # revise1-4 show courses
          id:    c[:id]
        }
      end

      {
        term_name: term_name,
        courses:   rows,
        term_avg:  mean(courses_sorted.map { |c| c[:current_score] }, rounding: rounding),
        term_gpa:  mean(courses_sorted.map { |c| c[:gpa_value]     }, rounding: rounding)
      }
    end

    # 5) summary
    {
      summary: {
        total_courses: normalized.size,
        avg_score:     mean(normalized.map { |c| c[:current_score] }, rounding: rounding),
        avg_gpa:       mean(normalized.map { |c| c[:gpa_value]     }, rounding: rounding)
      },
      terms: terms
    }
  end

  # internal helpers (courses)

  # Unify fields, normalize letter grade, parse time
  def self.normalize_course(h)
    h = symbolize_keys(h)

    start_time =
      begin
        h[:start_at] ? Time.parse(h[:start_at].to_s) : nil
      rescue
        nil
      end

    letter = normalize_letter(h[:final_grade])
    gpa    = letter ? LETTER_TO_GPA[letter] : nil

    {
      id:            h[:id],
      name:          h[:name],
      course_code:   h[:course_code],
      term_id:       h[:term_id],
      start_at:      h[:start_at],
      start_time:    start_time,
      final_grade:   h[:final_grade],
      current_score: h[:current_score].nil? ? nil : h[:current_score].to_f,
      letter_norm:   letter,
      gpa_value:     gpa
    }
  end

  # Semester display name: use mapping first; else try to extract at name head like "AU23" / "SP24"
  def self.term_name_for(course, term_id_map)
    if course[:term_id] && term_id_map[course[:term_id]]
      return term_id_map[course[:term_id]]
    end
    if course[:name].is_a?(String)
      if (m = course[:name].match(/\A([A-Z]{2}\d{2})\b/))
        return m[1]
      end
    end
    "Unknown"
  end

  def self.mean(arr, rounding: 1)
    vals = arr.compact
    return nil if vals.empty?
    factor = 10 ** rounding
    ((vals.sum.to_f / vals.size) * factor).round / factor.to_f
  end

  def self.symbolize_keys(h)
    return h unless h.is_a?(Hash)
    h.each_with_object({}) { |(k,v), acc| acc[k.to_sym] = v }
  end

  def self.normalize_letter(s)
    return nil if s.nil?
    str = s.to_s.strip.upcase
    str = str.tr("−–—", "-")
    LETTER_TO_GPA.key?(str) ? str : fallback_letter(str)
  end

  def self.fallback_letter(str)
    base = str.gsub(/[^A-Z\+\-]/, "")
    LETTER_TO_GPA.key?(base) ? base : nil
  end


  # Instructors: build archive by term 
  # INPUTS:
  # - courses: Array<Hash> (from Student1)
  # - instructors_by_course: Hash{ course_id(Integer) => [enrollment, ...] or error_hash }
  #
  # OUTPUT :
  # {
  #   summary: { courses_total:, courses_with_instructors:, courses_forbidden:, instructors_total: },
  #   terms: [
  #     {
  #       term_name: String,
  #       courses: [
  #         { course_id:, course_name:, instructor_count:, instructors:[{ id:, user_id:, name:, short_name:, html_url: }], forbidden: Boolean }
  #       ]
  #     }
  #   ]
  # }
  def self.build_instructors_archive(courses:, instructors_by_course:)
    courses = (courses || [])
    idx = index_courses_for_assignments(courses) # {id => {name, term_name}}

    # Construct courses course by course - Teacher records
    per_course = courses.map do |c|
      ch   = symbolize_keys(c)
      cid  = ch[:id] || ch['id']
      name = ch[:name] || ch['name']
      term = idx.dig(cid, :term_name) || extract_term_from_name(name)

      raw = instructors_by_course[cid]
      normalized =
        if raw.is_a?(Array)
          # TeacherEnrollment
          raw.map { |enr| normalize_instructor_enrollment(enr) }.compact
        elsif error_forbidden?(raw)
          # 403
          :forbidden
        else
          []
        end

      if normalized == :forbidden
        {
          course_id: cid,
          course_name: name,
          term_name: term,
          instructors: [],
          instructor_count: 0,
          forbidden: true
        }
      else
        {
          course_id: cid,
          course_name: name,
          term_name: term,
          instructors: normalized,
          instructor_count: normalized.size,
          forbidden: false
        }
      end
    end

    # group by term
    grouped = per_course.group_by { |x| x[:term_name] }
    terms_order = grouped.keys.sort_by { |t| [term_sort_key(t), t.to_s] }

    # yerm payload
    terms_payload = terms_order.map do |term|
      courses_payload = grouped[term].sort_by { |row| row[:course_name].to_s }
      { term_name: term, courses: courses_payload }
    end

    # summary
    courses_total = per_course.size
    courses_with  = per_course.count { |x| x[:instructor_count] > 0 }
    courses_forb  = per_course.count { |x| x[:forbidden] }
    instructors_total = per_course.sum { |x| x[:instructor_count] } 

    {
      summary: {
        courses_total: courses_total,
        courses_with_instructors: courses_with,
        courses_forbidden: courses_forb,
        instructors_total: instructors_total
      },
      terms: terms_payload
    }
  end

  #helpers (instructors)

  # identify {error:true, status:403, message:"Forbidden"}
  def self.error_forbidden?(obj)
    h = symbolize_keys(obj)
    h.is_a?(Hash) && h[:error] && h[:status].to_i == 403
  end

  # Normalize TeacherEnrollment to { id, user_id, name, short_name, html_url }
  # enrollment example：
  # {
  #   "id"=>11328053, "user_id"=>1612609, "course_id"=>..., "type"=>"TeacherEnrollment", ...,
  #   "html_url"=>"https://osu.instructure.com/courses/192288/users/1612609",
  #   "user"=>{ "id"=>1612609, "name"=>"Baha Amayreh", "short_name"=>"Baha Amayreh (amayreh.1)", ... }
  # }
  def self.normalize_instructor_enrollment(enr)
    h = symbolize_keys(enr)
    u = symbolize_keys(h[:user] || {})
    {
      id: h[:id],
      user_id: u[:id] || h[:user_id],
      name: u[:name],
      short_name: u[:short_name],
      html_url: h[:html_url]
    }
  rescue
    nil
  end



  # Assignments / Grades with submissions
  # INPUTS:
  # - courses: Array<Hash>, each having at least :id/'id' and :name/'name'
  # - grades_map: Hash{ course_id(Integer) => [ assignment_with_submission(Hash), ... ] }
  #
  # OUTPUT:
  # {
  #   summary: {
  #     total_assignments:, due_7d:, overdue:, graded_rate:, avg_assignment_score:
  #   },
  #   terms: [
  #     {
  #       term_name: String,
  #       term_counts: { total:, due_7d:, overdue:, graded: },
  #       upcoming: [ { course_id:, course_name:, id:, name:, due_at:, points_possible:, submission:{score:,grade:,submitted_at:,late:,missing:} }, ... ],
  #       courses: [
  #         {
  #           course_id:, course_name:,
  #           stats: { total:, due_7d:, overdue:, graded:, avg_score: },
  #           assignments: [
  #             { id:, name:, due_at:, points_possible:, grading_type:, submission_types:, submission:{ id:,score:,grade:,submitted_at:,workflow_state:,late:,missing: } }
  #           ]
  #         }
  #       ]
  #     }
  #   ]
  # }
  SAFE_FAR_FUTURE = Time.utc(2099,12,31)
  def self.build_assignments_archive(courses:, grades_map:, days: 7, upcoming_limit: 5, rounding: 1)
    # 1) course index: course_id -> { name, term_name }
    course_dict = index_courses_for_assignments(courses)

    # 2) normalize assignments to a flat array with course info attached
    flat = []
    grades_map.each do |course_id, arr|
      next unless arr.is_a?(Array)
      arr.each do |a|
        flat << normalize_assignment_for_stats(a, course_id: course_id, course_dict: course_dict)
      end
    end

    # 3) group by term -> by course
    grouped_by_term = flat.group_by { |x| x[:term_name] }
    terms_order = grouped_by_term.keys.sort_by { |t| [term_sort_key(t), t.to_s] }

    terms_payload = terms_order.map do |term|
      in_term = grouped_by_term[term] || []
      by_course = in_term.group_by { |x| x[:course_id] }

      term_counts = {
        total:   in_term.size,
        due_7d:  in_term.count { |x| due_within_days?(x[:due_time], days) },
        overdue: in_term.count { |x| overdue?(x[:due_time], x.dig(:submission, :submitted_at), x.dig(:submission, :late), x.dig(:submission, :missing)) },
        graded:  in_term.count { |x| graded?(x.dig(:submission, :workflow_state)) }
      }

      upcoming = in_term
        .select { |x| due_within_days?(x[:due_time], days) }
        .sort_by { |x| x[:due_time] || SAFE_FAR_FUTURE }
        .first(upcoming_limit)
        .map { |x| slim_assignment_for_output(x) }

      courses_payload = by_course.keys.sort_by { |cid| course_dict.dig(cid, :name).to_s }.map do |cid|
        arr = by_course[cid]
        {
          course_id:   cid,
          course_name: course_dict.dig(cid, :name) || "Course #{cid}",
          stats: {
            total:   arr.size,
            due_7d:  arr.count { |x| due_within_days?(x[:due_time], days) },
            overdue: arr.count { |x| overdue?(x[:due_time], x.dig(:submission, :submitted_at), x.dig(:submission, :late), x.dig(:submission, :missing)) },
            graded:  arr.count { |x| graded?(x.dig(:submission, :workflow_state)) },
            avg_score: mean(arr.map { |x| x.dig(:submission, :score) }, rounding: rounding)
          },
          assignments: arr.sort_by { |x| x[:due_time] || SAFE_FAR_FUTURE }.map { |x| full_assignment_for_output(x) }
        }
      end

      {
        term_name:   term,
        term_counts: term_counts,
        upcoming:    upcoming,
        courses:     courses_payload
      }
    end

    graded_scores = flat.map { |x| x.dig(:submission, :score) }.compact
    summary = {
      total_assignments: flat.size,
      due_7d:  flat.count { |x| due_within_days?(x[:due_time], days) },
      overdue: flat.count { |x| overdue?(x[:due_time], x.dig(:submission, :submitted_at), x.dig(:submission, :late), x.dig(:submission, :missing)) },
      graded_rate: percent_ratio(flat.count { |x| graded?(x.dig(:submission, :workflow_state)) }, flat.size, rounding: rounding),
      avg_assignment_score: mean(graded_scores, rounding: rounding)
    }

    { summary: summary, terms: terms_payload }
  end

  # nternal helpers (assignments)

  # Build course index for linking assignments -> {course_id => {name, term_name}}
  def self.index_courses_for_assignments(courses)
    (courses || []).each_with_object({}) do |c, acc|
      h = symbolize_keys(c)
      cid = h[:id] || h['id']
      name = h[:name] || h['name']
      term = extract_term_from_name(name)
      acc[cid] = { name: name, term_name: term }
    end
  end

  # Normalize an assignment hash and attach course info + parsed times
  # NOTE(TODO Student1): this expects "assignment with submission" (from get_grades)
  def self.normalize_assignment_for_stats(a, course_id:, course_dict:)
    h = symbolize_keys(a)
    sub = h[:submission].is_a?(Hash) ? symbolize_keys(h[:submission]) : {}

    due_time =
      begin
        h[:due_at] ? Time.parse(h[:due_at].to_s) : nil
      rescue
        nil
      end

    course_name = course_dict.dig(course_id, :name)
    term_name   = course_dict.dig(course_id, :term_name) || "Unknown"

    {
      course_id:   course_id,
      course_name: course_name,
      term_name:   term_name,

      # keep assignment key fields
      id:              h[:id],
      name:            h[:name],
      description:     h[:description],
      created_at:      h[:created_at],
      updated_at:      h[:updated_at],
      due_at:          h[:due_at],
      lock_at:         h[:lock_at],
      unlock_at:       h[:unlock_at],
      points_possible: (h[:points_possible].nil? ? nil : h[:points_possible].to_f),
      grading_type:    h[:grading_type],
      submission_types:h[:submission_types],
      workflow_state:  h[:workflow_state],
      due_time:        due_time,

      # keep submission key fields
      submission: {
        id:            sub[:id],
        score:         (sub[:score].nil? ? nil : sub[:score].to_f),
        grade:         sub[:grade],
        submitted_at:  sub[:submitted_at],
        assignment_id: sub[:assignment_id],
        user_id:       sub[:user_id],
        submission_type: sub[:submission_type],
        workflow_state:  sub[:workflow_state],
        grade_matches_current_submission: sub[:grade_matches_current_submission],
        graded_at:     sub[:graded_at],
        attempt:       sub[:attempt],
        late:          sub[:late],
        missing:       sub[:missing],
        late_policy_status: sub[:late_policy_status],
        excused:       sub[:excused]
      }
    }
  end

  # Reduced shape for term.upcoming
  def self.slim_assignment_for_output(x)
    {
      course_id:   x[:course_id],
      course_name: x[:course_name],
      id:          x[:id],
      name:        x[:name],
      due_at:      x[:due_at],
      points_possible: x[:points_possible],
      submission: {
        score:        x.dig(:submission, :score),
        grade:        x.dig(:submission, :grade),
        submitted_at: x.dig(:submission, :submitted_at),
        late:         x.dig(:submission, :late),
        missing:      x.dig(:submission, :missing)
      }
    }
  end

  # Full shape for course.assignments
  def self.full_assignment_for_output(x)
    {
      id:              x[:id],
      name:            x[:name],
      due_at:          x[:due_at],
      points_possible: x[:points_possible],
      grading_type:    x[:grading_type],
      submission_types:x[:submission_types],
      submission: {
        id:            x.dig(:submission, :id),
        score:         x.dig(:submission, :score),
        grade:         x.dig(:submission, :grade),
        submitted_at:  x.dig(:submission, :submitted_at),
        workflow_state:x.dig(:submission, :workflow_state),
        late:          x.dig(:submission, :late),
        missing:       x.dig(:submission, :missing)
      }
    }
  end

  # within N days from now (future due)
  def self.due_within_days?(due_time, days)
    return false unless due_time
    now = Time.now
    due_time > now && due_time <= now + days * 24 * 60 * 60
  end

  # overdue detection
  # priority:
  # - if Canvas flags missing/late, trust them
  # - else due_time < now and no submitted_at -> overdue
  def self.overdue?(due_time, submitted_at_str, late_flag, missing_flag)
    return !!missing_flag unless missing_flag.nil?
    return !!late_flag    unless late_flag.nil?
    return false unless due_time
    begin
      submitted = submitted_at_str ? Time.parse(submitted_at_str.to_s) : nil
    rescue
      submitted = nil
    end
    due_time < Time.now && submitted.nil?
  end

  # whether submission is graded
  def self.graded?(workflow_state)
    workflow_state.to_s.downcase == 'graded'
  end

  # percentage helper
  def self.percent_ratio(num, den, rounding: 1)
    return nil if den.to_i <= 0
    factor = 10 ** rounding
    (((num.to_f / den) * 100.0) * factor).round / factor.to_f
  end

  # optional: normalize score to percentage using points_possible
  def self.normalized_score(score, points_possible)
    return nil if score.nil? || points_possible.to_f <= 0.0
    (score.to_f / points_possible.to_f) * 100.0
  end

  # extract term code like "AU24"/"SP25" from course name
  def self.extract_term_from_name(name)
    return "Unknown" unless name.is_a?(String)
    if (m = name.match(/\b([A-Z]{2}\d{2})\b/))
      m[1]
    else
      "Unknown"
    end
  end

  # term sort key (year + season order)
  def self.term_sort_key(term)
    if term =~ /\A([A-Z]{2})(\d{2})\z/
      season = $1
      yy = $2.to_i
      season_order = { 'WI'=>1, 'SP'=>2, 'SU'=>3, 'AU'=>4 }
      [2000 + yy, season_order[season] || 0]
    else
      [0, 0]
    end
  end
end