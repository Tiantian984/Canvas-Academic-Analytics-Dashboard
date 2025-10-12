require_relative 'carmen_client'
require 'prawn'
require 'json'

class GradesASearch
  def initialize(token)
    @client = CarmenClient.new(token)
  end

  # search function
  def search_courses(keyword)
    keyword = keyword.to_s.strip.upcase
    return [] if keyword.empty?

    results = []
    courses = @client.get_current_courses

    courses.each do |course|
      #if class name matches
      if course['name'].upcase.include?(keyword)
        results << course
        next
      end

      # if teacher name matches
      teachers = @client.send(:make_request, "#{CarmenClient::BASE_URL}/courses/#{course['id']}/teachers")
      if teachers.is_a?(Array) && teachers.any? { |t| t['display_name'].upcase.include?(keyword) }
        course['instructors'] = teachers.map { |t| t['display_name'] }
        results << course
      end
    end

    results
  end

  # export transcript as PDF
  def export_transcript_pdf(output_dir = "output")
    grades_summary = @client.get_all_grades
    Dir.mkdir(output_dir) unless Dir.exist?(output_dir)
    file_path = File.join(output_dir, "transcript_#{Time.now.to_i}.pdf")

    Prawn::Document.generate(file_path) do |pdf|
      pdf.text "Student Transcript", size: 22, style: :bold, align: :center
      pdf.move_down 20

      grades_summary.each do |course|
        pdf.text "Course: #{course['course_name']}", size: 16, style: :bold
        pdf.move_down 5
        course['assignments'].each do |a|
          pdf.text "#{a['name']}: #{a['score']}/#{a['points_possible']} (#{a['grade']})"
        end
        pdf.move_down 10
      end
    end

    file_path
  end
end
