# lib/gradesASearch.rb
# This file is part of a planned extension to support grade search functionality in the future.
require_relative 'carmen_client'
require_relative 'data_processor'
require 'prawn'
require 'json'
require 'fileutils'

class GradesASearch
  def initialize(token)
    @client = CarmenClient.new(token)
  end

  # Course search by keyword
  # - match course name
  # - or teacher display_name
  def search_courses(keyword, semester_code = nil)
    kw = keyword.to_s.strip.upcase
    return [] if kw.empty?

    results = []
    courses = @client.get_current_courses(semester_code) # nil => no term filtering

    courses.each do |course|
      # match course name
      if course['name'].to_s.upcase.include?(kw)
        results << course
        next
      end

      # match teacher display_name
      teachers = safe_get("#{CarmenClient::BASE_URL}/courses/#{course['id']}/teachers")
      if teachers.is_a?(Array) && teachers.any? { |t| t['display_name'].to_s.upcase.include?(kw) }
        course = course.dup
        course['instructors'] = teachers.map { |t| t['display_name'] }
        results << course
      end
    end

    results
  end

  # Export transcript PDF
  # get current courses
  # for each course, pull assignments WITH submission
  # use Processor.build_assignments_archive to compute stats
  # render a readable PDF (summary + terms + per-course details)
  def export_transcript_pdf(output_dir = "output", days: 365, rounding: 1)
    FileUtils.mkdir_p(output_dir)

    courses = @client.get_current_courses(nil)
    courses = [] unless courses.is_a?(Array)     # <= guard

    grades_map = {}
    courses.each do |c|
      cid = c['id']
      arr = assignments_with_submission(cid)
      grades_map[cid] = arr.is_a?(Array) ? arr : []  # <= guard
    end

    archive = Processor.build_assignments_archive(
      courses: courses,
      grades_map: grades_map,
      days: days,
      upcoming_limit: 1000,
      rounding: rounding
    )

    file_path = File.join(output_dir, "transcript_#{Time.now.strftime('%Y%m%d_%H%M%S')}.pdf")

    Prawn::Document.generate(file_path) do |pdf|
      pdf.text "Student Transcript", size: 22, style: :bold, align: :center
      pdf.move_down 8
      pdf.text "Generated at: #{Time.now}", size: 9, align: :center
      pdf.move_down 16

      s = archive[:summary] || {}
      rows = [
        ["Total Assignments", s[:total_assignments] || 0],
        ["Graded Rate (%)",  s[:graded_rate] || "—"],
        ["Avg Assignment Score", s[:avg_assignment_score] || "—"]
      ]
      pdf.text "Overview", size: 16, style: :bold
      pdf.move_down 6
      pdf.table(rows, cell_style: { size: 10 })
      pdf.move_down 12

      (archive[:terms] || []).each_with_index do |term, idx|
        pdf.start_new_page if idx > 0
        pdf.text "Term: #{term[:term_name]}", size: 14, style: :bold
        if term[:term_counts]
          tc = term[:term_counts]
          pdf.move_down 6
          pdf.text "Assignments — total #{tc[:total]}, due in #{days}d #{tc[:due_7d]}, overdue #{tc[:overdue]}, graded #{tc[:graded]}", size: 10
        end

        pdf.move_down 8
        (term[:courses] || []).each do |course|
          name = course[:course_name].to_s
          name = "Course #{course[:course_id]}" if name.empty?
          pdf.text name, size: 12, style: :bold

          if course[:stats]
            st = course[:stats]
            pdf.move_down 3
            pdf.text "Stats: total #{st[:total]}, graded #{st[:graded]}, due #{st[:due_7d]}, overdue #{st[:overdue]}, avg score #{st[:avg_score] || '—'}", size: 9
          end

          table = [["Assignment", "Due", "Score", "Points", "Grade", "State"]]
          (course[:assignments] || []).each do |a|
            sub = a[:submission] || {}
            table << [
              (a[:name] || "—").to_s,
              (a[:due_at] || "—").to_s,
              (sub[:score] || "—").to_s,
              (a[:points_possible] || "—").to_s,
              (sub[:grade] || "—").to_s,
              (sub[:workflow_state] || "—").to_s
            ]
          end

          pdf.move_down 4
          pdf.table(table, header: true, row_colors: %w[FFFFFF F7F7F7], cell_style: { size: 9 }) { row(0).font_style = :bold }
          pdf.move_down 10
        end
      end
    end

    file_path
  end

  private

  def assignments_with_submission(course_id)
    url = "#{CarmenClient::BASE_URL}/courses/#{course_id}/assignments?include[]=submission&per_page=100"
    res = safe_get(url)
    res.is_a?(Array) ? res : []    # <= guard
  end

  def safe_get(url)
    @client.send(:make_request, url)
  rescue StandardError => e
    { 'error' => true, 'message' => e.message }
  end
end